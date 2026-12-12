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
      headers: <String, String>{'content-type': 'application/problem+json; charset=utf-8'},
    );

String _jwt({String sub = 'user-42'}) {
  String encode(Map<String, Object?> value) => base64Url
      .encode(utf8.encode(jsonEncode(value)))
      .replaceAll('=', '');
  final String header = encode(<String, Object?>{'alg': 'HS256', 'typ': 'JWT'});
  final String payload = encode(<String, Object?>{
    'sub': sub,
    'exp':
        DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/
        1000,
  });
  return '$header.$payload.signature';
}

http.Response _signInAnswer({String id = 'user-42'}) => _json(<String, Object?>{
  'succeeded': true,
  'message': 'تمت العملية بنجاح',
  'error': null,
  'data': <String, Object?>{
    'accessToken': _jwt(sub: id),
    'refreshToken': 'refresh-1',
    'user': <String, Object?>{
      'id': id,
      'email': 'a@b.com',
      'fullName': 'Ahmed Abouzeid',
      'phoneNumber': '01013540817',
      'dateOfBirth': '2004-05-06T00:00:00',
    },
  },
});

ApiAuthService _service(_FakeApi api, {DateTime Function()? clock}) =>
    ApiAuthService(
      config: _config,
      client: ApiClient(config: _config, httpClient: api.client),
      tokens: ApiTokenStore(),
      clock: clock,
    );

InMemorySecureStore get _store =>
    SecureStore.instance as InMemorySecureStore;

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

  test('sign in keeps the tokens in the secure store, never in preferences', () async {
    final _FakeApi api = _FakeApi(<String, http.Response>{
      'POST /api/Auth/login': _signInAnswer(),
    });
    final ApiAuthService service = _service(api);

    final AuthResult result = await service.signIn(
      email: 'a@b.com',
      password: 'Secret123!',
      rememberMe: true,
    );

    expect(result.ok, isTrue);
    expect(result.account?.id, 'user-42');
    expect(result.account?.email, 'a@b.com');
    expect(result.account?.fullName, 'Ahmed Abouzeid');
    expect(service.currentAccount?.id, 'user-42');
    expect(AccountScope.id, 'user-42');
    expect(api.lastBody['email'], 'a@b.com');

    final String? rawTokens = await _store.read(ApiTokenStore.storageKey);
    expect(rawTokens, isNotNull);
    final Map<String, dynamic> tokens =
        jsonDecode(rawTokens!) as Map<String, dynamic>;
    expect(tokens['accessToken'], isNotEmpty);
    expect(tokens['refreshToken'], 'refresh-1');
    expect(await _store.read(_sessionKey), isNotNull);

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getKeys().where((String key) => key.toLowerCase().contains('token')),
      isEmpty,
    );
  });

  test('sign in without remember me keeps the tokens off the device', () async {
    final _FakeApi api = _FakeApi(<String, http.Response>{
      'POST /api/Auth/login': _signInAnswer(),
    });
    final ApiAuthService service = _service(api);

    final AuthResult result = await service.signIn(
      email: 'a@b.com',
      password: 'Secret123!',
      rememberMe: false,
    );

    expect(result.ok, isTrue);
    expect(service.currentAccount, isNotNull);
    expect(await _store.read(ApiTokenStore.storageKey), isNull);
    expect(await _store.read(_sessionKey), isNull);
  });

  test('a wrong password maps to invalidCredentials and keeps the app string', () async {
    final _FakeApi api = _FakeApi(<String, http.Response>{
      'POST /api/Auth/login': _json(<String, Object?>{
        'succeeded': false,
        'message': 'حدث خطأ اثناء معالجة الطلب',
        'error': <String>['البريد الإلكتروني أو كلمة السر غير صحيحة'],
        'data': null,
      }, status: 400),
    });
    final ApiAuthService service = _service(api);

    final AuthResult result = await service.signIn(
      email: 'a@b.com',
      password: 'wrong',
      rememberMe: true,
    );

    expect(result.ok, isFalse);
    expect(result.error, AuthError.invalidCredentials);
    // The app translates this one itself, so no raw message is passed on.
    expect(result.message, isNull);
    expect(service.currentAccount, isNull);
  });

  test('a validation failure reaches the screen in the server\'s words', () async {
    final _FakeApi api = _FakeApi(<String, http.Response>{
      'POST /api/Auth/register': _problem(<String, Object?>{
        'PhoneNumber': <String>['صيغة رقم الهاتف غير صحيحة'],
      }),
    });
    final ApiAuthService service = _service(api);

    final AuthResult result = await service.signUp(
      firstName: 'Ahmed',
      lastName: 'Abouzeid',
      email: 'a@b.com',
      phoneNumber: '01013540817',
      dateOfBirth: '06/05/2004',
      password: 'Secret123!',
    );

    expect(result.ok, isFalse);
    expect(result.error, AuthError.unknown);
    expect(result.message, 'صيغة رقم الهاتف غير صحيحة');
  });

  test('sign up sends the ISO date and repeats the password as the confirmation', () async {
    final _FakeApi api = _FakeApi(<String, http.Response>{
      'POST /api/Auth/register': _json(<String, Object?>{
        'succeeded': true,
        'message': 'تمت العملية بنجاح',
        'error': null,
        'data': 'تم إرسال كود التحقق إلى بريدك الإلكتروني',
      }),
    });
    final ApiAuthService service = _service(api);

    final AuthResult result = await service.signUp(
      firstName: 'Ahmed',
      lastName: 'Abouzeid',
      email: 'a@b.com',
      phoneNumber: '01013540817',
      dateOfBirth: '06/05/2004',
      password: 'Secret123!',
    );

    final Map<String, dynamic> body = api.lastBody;
    expect(body['firstName'], 'Ahmed');
    expect(body['lastName'], 'Abouzeid');
    expect(body['email'], 'a@b.com');
    expect(body['phoneNumber'], '01013540817');
    expect(body['password'], 'Secret123!');
    expect(body['confirmPassword'], 'Secret123!');
    expect(body['dateOfBirth'], startsWith('2004-05-06T00:00:00'));

    // Two-step registration: the account exists, the code has not been
    // confirmed, and the app has no screen for it yet.
    expect(result.ok, isFalse);
    expect(result.error, AuthError.registrationPendingVerification);
    expect(result.message, 'تم إرسال كود التحقق إلى بريدك الإلكتروني');
  });

  test('sign up reports an email that is already registered', () async {
    final _FakeApi api = _FakeApi(<String, http.Response>{
      'POST /api/Auth/register': _json(<String, Object?>{
        'succeeded': false,
        'message': 'حدث خطأ اثناء معالجة الطلب',
        'error': <String>['البريد الإلكتروني مسجل بالفعل'],
        'data': null,
      }, status: 400),
    });
    final ApiAuthService service = _service(api);

    final AuthResult result = await service.signUp(
      firstName: 'Ahmed',
      lastName: 'Abouzeid',
      email: 'a@b.com',
      phoneNumber: '01013540817',
      dateOfBirth: '06/05/2004',
      password: 'Secret123!',
    );

    expect(result.error, AuthError.emailExists);
    expect(result.message, isNull);
  });

  test('restoreSession brings back the account saved with remember me', () async {
    final _FakeApi api = _FakeApi(<String, http.Response>{
      'POST /api/Auth/login': _signInAnswer(),
    });
    await _service(api).signIn(
      email: 'a@b.com',
      password: 'Secret123!',
      rememberMe: true,
    );

    // A new launch: no network, a fresh service, the same device store.
    final ApiAuthService next = _service(_FakeApi());
    final Account? account = await next.restoreSession();

    expect(account?.id, 'user-42');
    expect(account?.email, 'a@b.com');
    expect(next.currentAccount?.fullName, 'Ahmed Abouzeid');
    expect(AccountScope.id, 'user-42');
    expect(next.lastSessionIssue, isNull);
  });

  test('restoreSession reports a session older than thirty days', () async {
    await _store.write(
      _sessionKey,
      jsonEncode(<String, Object?>{
        'createdAt': DateTime.now()
            .subtract(const Duration(days: 40))
            .toIso8601String(),
        'account': <String, Object?>{'id': 'user-42', 'email': 'a@b.com'},
      }),
    );

    final ApiAuthService service = _service(_FakeApi());
    final Account? account = await service.restoreSession();

    expect(account, isNull);
    expect(service.lastSessionIssue, 'expired');
    expect(await _store.read(_sessionKey), isNull);
  });

  test('sign out clears the tokens and the saved session', () async {
    final _FakeApi api = _FakeApi(<String, http.Response>{
      'POST /api/Auth/login': _signInAnswer(),
    });
    final ApiAuthService service = _service(api);
    await service.signIn(
      email: 'a@b.com',
      password: 'Secret123!',
      rememberMe: true,
    );

    await service.signOut();

    expect(service.currentAccount, isNull);
    expect(AccountScope.isScoped, isFalse);
    expect(await _store.read(ApiTokenStore.storageKey), isNull);
    expect(await _store.read(_sessionKey), isNull);
  });

  test('the reset flow asks for a code, unlocks a token and sets the password', () async {
    final _FakeApi api = _FakeApi(<String, http.Response>{
      'POST /api/Auth/forgot-password': _json(<String, Object?>{
        'succeeded': true,
        'message': 'تمت العملية بنجاح',
        'error': null,
        'data': 'إذا كان البريد إلكتروني مسجلاً لدينا، تم إرسال كود التعيين بنجاح',
      }),
      'POST /api/Auth/verify-otp': _json(<String, Object?>{
        'succeeded': true,
        'message': 'تمت العملية بنجاح',
        'error': null,
        'data': <String, Object?>{'resetToken': 'reset-1'},
      }),
      'POST /api/Auth/reset-password': _json(<String, Object?>{
        'succeeded': true,
        'message': 'تمت العملية بنجاح',
        'error': null,
        'data': null,
      }),
    });
    final ApiAuthService service = _service(api);

    final ApiActionResult asked = await service.requestPasswordReset(
      email: 'a@b.com',
    );
    expect(asked.ok, isTrue);
    expect(asked.message, contains('كود التعيين'));

    final ApiActionResult verified = await service.verifyPasswordResetOtp(
      email: 'a@b.com',
      otp: '123456',
    );
    expect(verified.ok, isTrue);
    expect(verified.token, 'reset-1');
    expect(api.lastBody['otp'], '123456');

    final ApiActionResult reset = await service.resetPassword(
      email: 'a@b.com',
      token: verified.token!,
      newPassword: 'NewSecret123!',
    );
    expect(reset.ok, isTrue);
    final Map<String, dynamic> body = api.lastBody;
    expect(body['token'], 'reset-1');
    expect(body['newPassword'], 'NewSecret123!');
    expect(body['confirmNewPassword'], 'NewSecret123!');
  });

  test('a rejected code comes back with the server message', () async {
    final _FakeApi api = _FakeApi(<String, http.Response>{
      'POST /api/Auth/verify-otp': _json(<String, Object?>{
        'succeeded': false,
        'message': 'حدث خطأ اثناء معالجة الطلب',
        'error': <String>['رمز التحقق غير صحيح أو انتهت صلاحيته'],
        'data': null,
      }, status: 400),
    });
    final ApiAuthService service = _service(api);

    final ApiActionResult result = await service.verifyPasswordResetOtp(
      email: 'a@b.com',
      otp: '000000',
    );

    expect(result.ok, isFalse);
    expect(result.message, 'رمز التحقق غير صحيح أو انتهت صلاحيته');
  });

  test('changing the password is refused: the API has no endpoint for it', () async {
    final ApiAuthService service = _service(_FakeApi());

    expect(
      await service.changePassword(
        currentPassword: 'Secret123!',
        newPassword: 'NewSecret123!',
      ),
      isFalse,
    );
  });

  test('a wrong password never wipes the device', () async {
    final _FakeApi api = _FakeApi(<String, http.Response>{
      'POST /api/Auth/login': _signInAnswer(),
    });
    final ApiAuthService service = _service(api);
    await service.signIn(
      email: 'a@b.com',
      password: 'Secret123!',
      rememberMe: true,
    );

    api.responses['POST /api/Auth/login'] = _json(<String, Object?>{
      'succeeded': false,
      'message': 'حدث خطأ اثناء معالجة الطلب',
      'error': <String>['البريد الإلكتروني أو كلمة السر غير صحيحة'],
      'data': null,
    }, status: 400);

    final bool deleted = await service.deleteCurrentAccount(
      password: 'wrong',
    );

    expect(deleted, isFalse);
    expect(service.currentAccount, isNotNull);
    expect(await _store.read(ApiTokenStore.storageKey), isNotNull);
  });

  test('the app is told it is connected to a real account service', () {
    expect(_service(_FakeApi()).isServerConnected, isTrue);
  });
}
