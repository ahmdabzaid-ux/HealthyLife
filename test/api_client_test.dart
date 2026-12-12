import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/api/api_client.dart';
import 'package:healthylife/services/api/api_config.dart';
import 'package:healthylife/services/api/api_exception.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const ApiConfig _config = ApiConfig(
  baseUrl: 'https://api.test',
  requestTimeout: Duration(milliseconds: 200),
);

ApiClient _client(
  MockClientHandler handler, {
  String? token = 'token-123',
  TokenRefresher? refresh,
  ApiConfig config = _config,
}) => ApiClient(
  config: config,
  readAccessToken: () async => token,
  refreshTokens: refresh,
  httpClient: MockClient(handler),
);

/// Runs [call] and returns the failure it threw.
Future<ApiException> _failure(Future<Object?> call) async {
  try {
    await call;
  } on ApiException catch (error) {
    return error;
  }
  fail('the call was expected to fail');
}

void main() {
  test('sends JSON and the bearer token to the configured base URL', () async {
    late http.Request seen;
    final ApiClient client = _client((http.Request request) async {
      seen = request;
      return http.Response(
        jsonEncode(<String, Object?>{'succeeded': true}),
        200,
        headers: <String, String>{'content-type': 'application/json; charset=utf-8'},
      );
    });

    final ApiResponse response = await client.post(
      '/api/Auth/login',
      body: <String, String>{'email': 'a@b.com'},
      authenticated: true,
    );

    expect(seen.method, 'POST');
    expect(seen.url.toString(), 'https://api.test/api/Auth/login');
    expect(seen.headers['Authorization'], 'Bearer token-123');
    expect(seen.headers['Content-Type'], contains('application/json'));
    expect(jsonDecode(seen.body), <String, String>{'email': 'a@b.com'});
    expect(response.ok, isTrue);
    expect(response.json['succeeded'], isTrue);
  });

  test('a base URL with a trailing slash does not double it', () {
    const ApiConfig config = ApiConfig(baseUrl: 'https://api.test/');
    expect(
      config.uri('/api/Water/today').toString(),
      'https://api.test/api/Water/today',
    );
    expect(
      config.uri('api/Water/today').toString(),
      'https://api.test/api/Water/today',
    );
  });

  test('no token is attached when the call is not authenticated', () async {
    late http.Request seen;
    final ApiClient client = _client((http.Request request) async {
      seen = request;
      return http.Response('{}', 200);
    });

    await client.post('/api/Auth/login', body: <String, String>{'a': 'b'});

    expect(seen.headers.containsKey('Authorization'), isFalse);
  });

  test('validation details keep their field names and Arabic messages', () async {
    final ApiClient client = _client(
      (http.Request request) async => http.Response(
        jsonEncode(<String, Object?>{
          'title': 'One or more validation errors occurred.',
          'status': 400,
          'errors': <String, Object?>{
            'PhoneNumber': <String>['صيغة رقم الهاتف غير صحيحة'],
            'Password': <String>[
              'كلمة السر مطلوبة',
              'كلمة السر يجب ألا تقل عن 8 أحرف',
            ],
          },
        }),
        400,
        headers: <String, String>{'content-type': 'application/problem+json; charset=utf-8'},
      ),
    );

    final ApiException error = await _failure(
      client.post('/api/Auth/register', body: <String, String>{}),
    );

    expect(error.failure, ApiFailure.validation);
    expect(error.statusCode, 400);
    expect(error.fieldErrors['PhoneNumber'], <String>['صيغة رقم الهاتف غير صحيحة']);
    expect(error.fieldErrors['Password']?.length, 2);
    expect(error.message, 'صيغة رقم الهاتف غير صحيحة');
  });

  test('the API envelope error list becomes the messages', () async {
    final ApiClient client = _client(
      (http.Request request) async => http.Response(
        jsonEncode(<String, Object?>{
          'succeeded': false,
          'message': 'حدث خطأ اثناء معالجة الطلب',
          'error': <String>['البريد الإلكتروني أو كلمة السر غير صحيحة'],
          'data': null,
        }),
        400,
        headers: <String, String>{'content-type': 'application/json; charset=utf-8'},
      ),
    );

    final ApiException error = await _failure(client.post('/api/Auth/login'));

    expect(error.failure, ApiFailure.business);
    expect(error.message, 'البريد الإلكتروني أو كلمة السر غير صحيحة');
    expect(error.fieldErrors, isEmpty);
  });

  test('a 401 with an empty body carries no message of its own', () async {
    final ApiClient client = _client(
      (http.Request request) async => http.Response('', 401),
    );

    final ApiException error = await _failure(client.get('/api/Profile'));

    expect(error.isUnauthorized, isTrue);
    expect(error.message, isNull);
  });

  test('a body that is not JSON never reaches the caller', () async {
    final ApiClient client = _client(
      (http.Request request) async => http.Response(
        '<html><body>Gateway error</body></html>',
        500,
        headers: <String, String>{'content-type': 'text/html'},
      ),
    );

    final ApiException error = await _failure(client.get('/api/Profile'));

    expect(error.failure, ApiFailure.server);
    expect(error.messages, isEmpty);
    expect(error.message, isNull);
  });

  test('a network failure is reported as one', () async {
    final ApiClient client = _client(
      (http.Request request) async =>
          throw http.ClientException('connection closed'),
    );

    final ApiException error = await _failure(client.post('/api/Auth/login'));

    expect(error.failure, ApiFailure.network);
    expect(error.message, isNull);
  });

  test('an answer slower than the timeout is a timeout', () async {
    final ApiClient client = _client((http.Request request) async {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      return http.Response('{}', 200);
    });

    final ApiException error = await _failure(client.get('/api/Profile'));

    expect(error.failure, ApiFailure.timeout);
  });

  test('a 401 renews the token once and retries the call', () async {
    String token = 'stale';
    int calls = 0;
    final ApiClient client = ApiClient(
      config: _config,
      readAccessToken: () async => token,
      refreshTokens: () async {
        token = 'fresh';
        return true;
      },
      httpClient: MockClient((http.Request request) async {
        calls++;
        if (request.headers['Authorization'] == 'Bearer fresh') {
          return http.Response(jsonEncode(<String, Object?>{'ok': true}), 200);
        }
        return http.Response('', 401);
      }),
    );

    final ApiResponse response = await client.get('/api/Profile');

    expect(calls, 2);
    expect(response.ok, isTrue);
    expect(response.json['ok'], isTrue);
  });

  test('a 401 without a refresher is not retried', () async {
    int calls = 0;
    final ApiClient client = _client((http.Request request) async {
      calls++;
      return http.Response('', 401);
    });

    await _failure(client.get('/api/Profile'));

    expect(calls, 1);
  });
}
