import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/api/api_auth_service.dart';
import 'package:healthylife/services/api/api_client.dart';
import 'package:healthylife/services/api/api_config.dart';
import 'package:healthylife/services/api/api_tokens.dart';
import 'package:healthylife/services/auth_service.dart';
import 'package:healthylife/services/reminders/reminder_scheduler.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Signing up is two calls on this backend: register creates the account, and
/// verify-registration-otp is what makes it usable and signs it in. These are
/// the three registration calls, against a mocked HTTP layer.
const ApiConfig _config = ApiConfig(baseUrl: 'https://api.test');
const String _sessionKey = 'healthylife.api.session.v1';

/// The real scheduler needs the notification plugin, which tests do not have.
class _NoopScheduler implements ReminderScheduler {
  @override
  Future<void> init() async {}

  @override
  Future<void> replaceAll(List<DailyReminder> reminders) async {}

  @override
  Future<void> cancelAll() async {}

  @override
  Future<bool> requestPermission() async => false;

  @override
  bool get isAvailable => true;
}

/// A stand-in backend: answers by "METHOD /path" and records every request.
class _FakeApi {
  _FakeApi([Map<String, http.Response>? responses])
    : responses = responses ?? <String, http.Response>{};

  final Map<String, http.Response> responses;
  final List<http.Request> requests = <http.Request>[];

  MockClient get client => MockClient((http.Request request) async {
    requests.add(request);
    final String key = '${request.method} ${request.url.path}';
    return responses[key] ?? http.Response('{}', 404);
  });

  http.Request get last => requests.last;

  Map<String, dynamic> get lastBody =>
      jsonDecode(last.body) as Map<String, dynamic>;
}

http.Response _json(Object? body, {int status = 200}) => http.Response(
  jsonEncode(body),
  status,
  headers: <String, String>{'content-type': 'application/json; charset=utf-8'},
);

http.Response _problem(Map<String, Object?> errors, {int status = 400}) =>
    http.Response(
      jsonEncode(<String, Object?>{'status': status, 'errors': errors}),
      status,
      headers: <String, String>{
        'content-type': 'application/problem+json; charset=utf-8',
      },
    );

/// The envelope every endpoint of this API answers with.
http.Response _envelope({
  required bool succeeded,
  String? message,
  List<String>? error,
  Object? data,
  int status = 200,
}) => _json(<String, Object?>{
  'succeeded': succeeded,
  'message': message,
  'error': error,
  'data': data,
}, status: status);

String _jwt({String sub = 'user-42'}) {
  String encode(Map<String, Object?> value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  final String header = encode(<String, Object?>{'alg': 'HS256', 'typ': 'JWT'});
  final String payload = encode(<String, Object?>{
    'sub': sub,
    'exp':
        DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/
        1000,
  });
  return '$header.$payload.signature';
}

/// What POST /api/Auth/register answers: the account is created, the code is
/// on its way, and there are no tokens yet.
http.Response get _registerAnswer => _envelope(
  succeeded: true,
  message: 'تمت العملية بنجاح',
  data: 'تم إرسال كود التحقق إلى بريدك الإلكتروني',
);

/// What POST /api/Auth/verify-registration-otp answers: the tokens and the
/// account, in the shape AuthResponseDto declares.
http.Response get _verifyAnswer => _envelope(
  succeeded: true,
  message: 'تمت العملية بنجاح',
  data: <String, Object?>{
    'token': _jwt(),
    'refreshToken': 'refresh-1',
    'refreshTokenExpiresAt': DateTime.now()
        .add(const Duration(days: 7))
        .toIso8601String(),
    'userId': 'user-42',
    'userName': 'Ahmed Abouzeid',
    'email': 'a@b.com',
    'role': 'User',
    'isNewUser': true,
  },
);

ApiAuthService _service(_FakeApi api) => ApiAuthService(
  config: _config,
  client: ApiClient(config: _config, httpClient: api.client),
  tokens: ApiTokenStore(),
);

InMemorySecureStore get _store =>
    SecureStore.instance as InMemorySecureStore;

Future<AuthResult> _signUp(ApiAuthService service) => service.signUp(
  firstName: 'Ahmed',
  lastName: 'Abouzeid',
  email: 'a@b.com',
  phoneNumber: '01013540817',
  dateOfBirth: '06/05/2004',
  password: 'Secret123!',
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SecureStore.instance = InMemorySecureStore();
    ReminderScheduler.instance = _NoopScheduler();
    AccountScope.set(null);
  });

  tearDown(() {
    ReminderScheduler.instance = LocalReminderScheduler();
    SecureStore.instance = const PlatformSecureStore();
    AccountScope.set(null);
  });

  test('register creates the account but signs nobody in until the code', () async {
    final _FakeApi api = _FakeApi(<String, http.Response>{
      'POST /api/Auth/register': _registerAnswer,
    });
    final ApiAuthService service = _service(api);

    final AuthResult result = await _signUp(service);

    expect(api.last.url.path, '/api/Auth/register');
    expect(result.ok, isFalse);
    expect(result.error, AuthError.registrationPendingVerification);
    expect(result.message, 'تم إرسال كود التحقق إلى بريدك الإلكتروني');

    // Nothing to sign in with yet.
    expect(service.currentAccount, isNull);
    expect(AccountScope.isScoped, isFalse);
    expect(await _store.read(ApiTokenStore.storageKey), isNull);
    expect(await _store.read(_sessionKey), isNull);
  });

  test('the emailed code signs the account in and keeps the tokens', () async {
    final _FakeApi api = _FakeApi(<String, http.Response>{
      'POST /api/Auth/verify-registration-otp': _verifyAnswer,
    });
    final ApiAuthService service = _service(api);

    final AuthResult result = await service.verifyRegistrationOtp(
      email: 'a@b.com',
      otp: '123456',
    );

    expect(api.last.url.path, '/api/Auth/verify-registration-otp');
    final Map<String, dynamic> body = api.lastBody;
    expect(body['email'], 'a@b.com');
    expect(body['otp'], '123456');

    expect(result.ok, isTrue);
    expect(result.account?.id, 'user-42');
    expect(result.account?.email, 'a@b.com');
    expect(service.currentAccount?.id, 'user-42');
    expect(AccountScope.id, 'user-42');

    final String? rawTokens = await _store.read(ApiTokenStore.storageKey);
    expect(rawTokens, isNotNull);
    final Map<String, dynamic> tokens =
        jsonDecode(rawTokens!) as Map<String, dynamic>;
    expect(tokens['accessToken'], isNotEmpty);
    expect(tokens['refreshToken'], 'refresh-1');
    expect(await _store.read(_sessionKey), isNotNull);

    // The tokens stay out of the plain preferences.
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getKeys().where((String key) => key.toLowerCase().contains('token')),
      isEmpty,
    );
  });

  test('a wrong or expired code keeps the user out and passes the message on', () async {
    final _FakeApi api = _FakeApi(<String, http.Response>{
      'POST /api/Auth/verify-registration-otp': _envelope(
        succeeded: false,
        message: 'حدث خطأ اثناء معالجة الطلب',
        error: <String>['كود التحقق غير صحيح أو انتهت صلاحيته'],
        status: 400,
      ),
    });
    final ApiAuthService service = _service(api);

    final AuthResult result = await service.verifyRegistrationOtp(
      email: 'a@b.com',
      otp: '000000',
    );

    expect(result.ok, isFalse);
    expect(result.message, 'كود التحقق غير صحيح أو انتهت صلاحيته');
    expect(result.account, isNull);
    expect(service.currentAccount, isNull);
    expect(await _store.read(ApiTokenStore.storageKey), isNull);
  });

  test('a code the server accepts without a token does not sign in', () async {
    final _FakeApi api = _FakeApi(<String, http.Response>{
      'POST /api/Auth/verify-registration-otp': _envelope(
        succeeded: true,
        message: 'تم تأكيد الحساب',
        data: null,
      ),
    });
    final ApiAuthService service = _service(api);

    final AuthResult result = await service.verifyRegistrationOtp(
      email: 'a@b.com',
      otp: '123456',
    );

    expect(result.ok, isFalse);
    expect(result.message, 'تم تأكيد الحساب');
    expect(service.currentAccount, isNull);
  });

  test('resending asks for a new code for the same address', () async {
    final _FakeApi api = _FakeApi(<String, http.Response>{
      'POST /api/Auth/resend-registration-otp': _envelope(
        succeeded: true,
        message: 'تمت العملية بنجاح',
        data: 'تم إرسال كود تحقق جديد',
      ),
    });
    final ApiAuthService service = _service(api);

    final AuthResult result = await service.resendRegistrationOtp(
      email: 'a@b.com',
    );

    expect(api.last.url.path, '/api/Auth/resend-registration-otp');
    expect(api.lastBody['email'], 'a@b.com');
    expect(result.ok, isTrue);
    expect(result.message, 'تم إرسال كود تحقق جديد');
  });

  test('a resend the server refuses comes back in its own words', () async {
    final _FakeApi api = _FakeApi(<String, http.Response>{
      'POST /api/Auth/resend-registration-otp': _envelope(
        succeeded: false,
        message: 'حدث خطأ اثناء معالجة الطلب',
        error: <String>['لا يوجد طلب تسجيل معلق لهذا البريد الإلكتروني'],
        status: 400,
      ),
    });
    final ApiAuthService service = _service(api);

    final AuthResult result = await service.resendRegistrationOtp(
      email: 'a@b.com',
    );

    expect(result.ok, isFalse);
    expect(result.message, 'لا يوجد طلب تسجيل معلق لهذا البريد الإلكتروني');
  });

  test('a validation failure on the code reaches the screen as written', () async {
    final _FakeApi api = _FakeApi(<String, http.Response>{
      'POST /api/Auth/verify-registration-otp': _problem(<String, Object?>{
        'Otp': <String>['كود التحقق مطلوب'],
      }),
    });
    final ApiAuthService service = _service(api);

    final AuthResult result = await service.verifyRegistrationOtp(
      email: 'a@b.com',
      otp: '',
    );

    expect(result.ok, isFalse);
    expect(result.message, 'كود التحقق مطلوب');
  });
}
