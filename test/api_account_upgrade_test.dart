import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/api/api_auth_service.dart';
import 'package:healthylife/services/api/api_client.dart';
import 'package:healthylife/services/api/api_config.dart';
import 'package:healthylife/services/api/api_tokens.dart';
import 'package:healthylife/services/api/local_account_upgrade.dart';
import 'package:healthylife/services/auth_service.dart';
import 'package:healthylife/services/local_water_repository.dart';
import 'package:healthylife/services/reminders/reminder_scheduler.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const ApiConfig _config = ApiConfig(baseUrl: 'https://api.test');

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

class _FakeApi {
  _FakeApi(this.responses);

  final Map<String, http.Response> responses;
  final List<http.Request> requests = <http.Request>[];

  MockClient get client => MockClient((http.Request request) async {
    requests.add(request);
    final String key = '${request.method} ${request.url.path}';
    return responses[key] ?? http.Response('{}', 404);
  });
}

String _jwt({required String sub}) {
  String encode(Map<String, Object?> value) => base64Url
      .encode(utf8.encode(jsonEncode(value)))
      .replaceAll('=', '');
  return '${encode(<String, Object?>{'alg': 'HS256'})}.'
      '${encode(<String, Object?>{'sub': sub, 'exp': 4102444800})}.sig';
}

http.Response _signInAnswer({required String id, required String email}) =>
    http.Response(
      jsonEncode(<String, Object?>{
        'succeeded': true,
        'message': 'تمت العملية بنجاح',
        'error': null,
        'data': <String, Object?>{
          'accessToken': _jwt(sub: id),
          'refreshToken': 'refresh-1',
          'user': <String, Object?>{
            'id': id,
            'email': email,
            'fullName': 'Ahmed Abouzeid',
            'phoneNumber': '01013540817',
            'dateOfBirth': '2004-05-06T00:00:00',
          },
        },
      }),
      200,
      headers: <String, String>{
        'content-type': 'application/json; charset=utf-8',
      },
    );

ApiAuthService _service(_FakeApi api) => ApiAuthService(
  config: _config,
  client: ApiClient(config: _config, httpClient: api.client),
  tokens: ApiTokenStore(),
  upgrade: LocalAccountUpgrade(),
);

/// The account a build that signed in on the device would have left behind.
Future<void> _seedDeviceAccount({
  required String id,
  required String email,
}) => SecureStore.instance.write(
  LocalAuthService.accountsKey,
  jsonEncode(<Map<String, Object?>>[
    <String, Object?>{
      'id': id,
      'email': email,
      'fullName': 'Ahmed Abouzeid',
      'phoneNumber': '01013540817',
      'dateOfBirth': '2004-05-06',
      'salt': 'c2FsdA==',
      'passwordHash': 'aGFzaA==',
      'createdAt': '2026-01-01T00:00:00',
      'iterations': 1000,
    },
  ]),
);

/// History written under the device account, the way the old build left it.
Future<void> _seedWater({required String scope, required int amountMl}) async {
  AccountScope.set(scope);
  PrefsCache.clear();
  await LocalWaterRepository().addEntry(
    amountMl: amountMl,
    dateTime: DateTime(2026, 12, 10, 9),
  );
  AccountScope.set(null);
  PrefsCache.clear();
}

Future<int> _waterUnder(String scope) async {
  AccountScope.set(scope);
  PrefsCache.clear();
  final entries = await LocalWaterRepository().getEntries();
  final int total = entries.fold<int>(
    0,
    (int sum, entry) => sum + entry.amountMl,
  );
  AccountScope.set(null);
  PrefsCache.clear();
  return total;
}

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

  test('signing in with the same email keeps the history already on the device', () async {
    await _seedDeviceAccount(id: 'acc_1', email: 'a@b.com');
    await _seedWater(scope: 'acc_1', amountMl: 500);

    final _FakeApi api = _FakeApi(<String, http.Response>{
      'POST /api/Auth/login': _signInAnswer(id: 'user-42', email: 'a@b.com'),
    });
    final ApiAuthService service = _service(api);

    final AuthResult result = await service.signIn(
      email: 'a@b.com',
      password: 'Secret123!',
      rememberMe: true,
    );

    expect(result.ok, isTrue);
    expect(result.account?.id, 'user-42');
    // The session reads the records the device already had.
    expect(AccountScope.accountId, 'acc_1');
    expect(service.lastUpgrade?.outcome, UpgradeOutcome.matchedByEmail);
    expect(service.lastUpgrade?.localAccountId, 'acc_1');

    AccountScope.set('acc_1');
    PrefsCache.clear();
    final entries = await LocalWaterRepository().getEntries();
    expect(entries.single.amountMl, 500);
  });

  test('a different email opens empty and leaves the history where it is', () async {
    await _seedDeviceAccount(id: 'acc_1', email: 'a@b.com');
    await _seedWater(scope: 'acc_1', amountMl: 500);

    final _FakeApi api = _FakeApi(<String, http.Response>{
      'POST /api/Auth/login': _signInAnswer(id: 'user-9', email: 'other@b.com'),
    });
    final ApiAuthService service = _service(api);

    final AuthResult result = await service.signIn(
      email: 'other@b.com',
      password: 'Secret123!',
      rememberMe: true,
    );

    expect(result.ok, isTrue);
    expect(AccountScope.accountId, 'user-9');
    expect(service.lastUpgrade?.outcome, UpgradeOutcome.none);
    expect(await _waterUnder('user-9'), 0);
    // Nothing was deleted: the other account still holds its history.
    expect(await _waterUnder('acc_1'), 500);
    expect(await LocalAccountUpgrade().hasLink('user-9'), isFalse);
  });

  test('a restored session keeps the linked records', () async {
    await _seedDeviceAccount(id: 'acc_1', email: 'a@b.com');
    await _seedWater(scope: 'acc_1', amountMl: 750);

    final _FakeApi api = _FakeApi(<String, http.Response>{
      'POST /api/Auth/login': _signInAnswer(id: 'user-42', email: 'a@b.com'),
    });
    await _service(api).signIn(
      email: 'a@b.com',
      password: 'Secret123!',
      rememberMe: true,
    );

    // A later launch, with no network at all.
    final ApiAuthService next = _service(_FakeApi(<String, http.Response>{}));
    final Account? account = await next.restoreSession();

    expect(account?.id, 'user-42');
    expect(AccountScope.accountId, 'acc_1');
    expect(await _waterUnder('acc_1'), 750);
  });

  test('deleting the account clears the records it was using', () async {
    await _seedDeviceAccount(id: 'acc_1', email: 'a@b.com');
    await _seedWater(scope: 'acc_1', amountMl: 500);

    final _FakeApi api = _FakeApi(<String, http.Response>{
      'POST /api/Auth/login': _signInAnswer(id: 'user-42', email: 'a@b.com'),
    });
    final ApiAuthService service = _service(api);
    await service.signIn(
      email: 'a@b.com',
      password: 'Secret123!',
      rememberMe: true,
    );

    final bool deleted = await service.deleteCurrentAccount(
      password: 'Secret123!',
    );

    expect(deleted, isTrue);
    expect(AccountScope.accountId, isNull);
    expect(await _waterUnder('acc_1'), 0);
    expect(await LocalAccountUpgrade().hasLink('user-42'), isFalse);
  });

  test('detaching goes back to the server scope and deletes nothing', () async {
    await _seedDeviceAccount(id: 'acc_1', email: 'a@b.com');
    await _seedWater(scope: 'acc_1', amountMl: 500);

    final _FakeApi api = _FakeApi(<String, http.Response>{
      'POST /api/Auth/login': _signInAnswer(id: 'user-42', email: 'a@b.com'),
    });
    final ApiAuthService service = _service(api);
    await service.signIn(
      email: 'a@b.com',
      password: 'Secret123!',
      rememberMe: true,
    );

    await service.detachLocalData();

    expect(AccountScope.accountId, 'user-42');
    expect(await LocalAccountUpgrade().hasLink('user-42'), isFalse);
    expect(await _waterUnder('user-42'), 0);
    // The device's own history is still there for when it is linked again.
    expect(await _waterUnder('acc_1'), 500);
  });

  test('a sign-in that matches nothing on the device reports no upgrade', () async {
    final _FakeApi api = _FakeApi(<String, http.Response>{
      'POST /api/Auth/login': _signInAnswer(id: 'user-42', email: 'a@b.com'),
    });
    final ApiAuthService service = _service(api);

    await service.signIn(
      email: 'a@b.com',
      password: 'Secret123!',
      rememberMe: true,
    );

    expect(AccountScope.accountId, 'user-42');
    expect(service.lastUpgrade?.outcome, UpgradeOutcome.none);
    expect(service.lastUpgrade?.usesDeviceAccount, isFalse);
  });
}
