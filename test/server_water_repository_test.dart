import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/api/api_client.dart';
import 'package:healthylife/services/api/api_config.dart';
import 'package:healthylife/services/api/api_sync.dart';
import 'package:healthylife/services/api/server_water_repository.dart';
import 'package:healthylife/services/auth_service.dart';
import 'package:healthylife/services/local_water_repository.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const ApiConfig _config = ApiConfig(baseUrl: 'https://api.test');

const Account _account = Account(
  id: 'user-42',
  email: 'a@b.com',
  fullName: 'Ahmed Abouzeid',
  phoneNumber: '01013540817',
  dateOfBirth: '2004-05-06',
  salt: '',
  passwordHash: '',
  createdAt: '2026-12-11T00:00:00',
);

/// A stand-in account service, so these tests say only whether someone is
/// signed in.
class _FakeAuth implements AuthService {
  _FakeAuth(this.account);

  final Account? account;

  @override
  Account? get currentAccount => account;

  @override
  bool get isServerConnected => true;

  @override
  Duration get pauseRemaining => Duration.zero;

  @override
  String? lastSessionIssue;

  @override
  void clearSessionIssue() => lastSessionIssue = null;

  @override
  Future<Account?> restoreSession() async => account;

  @override
  Future<AuthResult> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) async => const AuthResult(ok: false);

  @override
  Future<AuthResult> signUp({
    required String firstName,
    required String lastName,
    required String email,
    required String phoneNumber,
    required String dateOfBirth,
    required String password,
  }) async => const AuthResult(ok: false);

  @override
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async => false;

  @override
  Future<void> signOut() async {}

  @override
  Future<bool> deleteCurrentAccount({required String password}) async => false;
}

class _Calls {
  final List<http.Request> requests = <http.Request>[];

  ApiSync sync({int status = 200, Object? body}) => ApiSync(
    client: ApiClient(
      config: _config,
      httpClient: MockClient((http.Request request) async {
        requests.add(request);
        return http.Response(
          jsonEncode(body ?? <String, Object?>{'succeeded': true}),
          status,
          headers: <String, String>{
            'content-type': 'application/json; charset=utf-8',
          },
        );
      }),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SecureStore.instance = InMemorySecureStore();
    AccountScope.set(null);
    AuthService.instance = _FakeAuth(_account);
  });

  tearDown(() {
    AuthService.instance = LocalAuthService();
    ApiSync.instance = ApiSync();
    AccountScope.set(null);
  });

  test('a new entry is saved on the device and posted to the API', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();
    final ServerWaterRepository repository = ServerWaterRepository(
      local: LocalWaterRepository(),
    );

    await repository.addEntry(amountMl: 250, dateTime: DateTime(2026, 12, 11, 9));

    final entries = await repository.getEntries();
    expect(entries.length, 1);
    expect(entries.single.amountMl, 250);

    expect(calls.requests.length, 1);
    expect(calls.requests.single.method, 'POST');
    expect(calls.requests.single.url.path, '/api/Water');
    expect(jsonDecode(calls.requests.single.body), <String, int>{'amountMl': 250});
  });

  test('with nobody signed in the entry stays on the device', () async {
    AuthService.instance = _FakeAuth(null);
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();
    final ServerWaterRepository repository = ServerWaterRepository(
      local: LocalWaterRepository(),
    );

    await repository.addEntry(amountMl: 500, dateTime: DateTime(2026, 12, 11));

    expect((await repository.getEntries()).length, 1);
    expect(calls.requests, isEmpty);
  });

  test('a refused entry is kept: the tap is never lost to the network', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync(status: 500);
    final ServerWaterRepository repository = ServerWaterRepository(
      local: LocalWaterRepository(),
    );

    await repository.addEntry(amountMl: 750, dateTime: DateTime(2026, 12, 11));

    expect((await repository.getEntries()).single.amountMl, 750);
    expect(calls.requests.length, 1);
  });

  test('an amount the API would refuse is not sent', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();
    final ServerWaterRepository repository = ServerWaterRepository(
      local: LocalWaterRepository(),
    );

    await repository.addEntry(amountMl: 2500, dateTime: DateTime(2026, 12, 11));

    expect((await repository.getEntries()).single.amountMl, 2500);
    expect(calls.requests, isEmpty);
  });

  test('the goal and the reminders stay on the device', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();
    final ServerWaterRepository repository = ServerWaterRepository(
      local: LocalWaterRepository(),
    );

    await repository.setDailyGoalMl(2000);
    await repository.setRemindersEnabled(true);
    await repository.setReminderTimes(<String>['09:00', '15:00']);

    expect(await repository.getDailyGoalMl(), 2000);
    expect(await repository.getRemindersEnabled(), isTrue);
    expect(await repository.getReminderTimes(), <String>['09:00', '15:00']);
    expect(calls.requests, isEmpty);
  });

  test('deleting and editing stay on the device', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();
    final ServerWaterRepository repository = ServerWaterRepository(
      local: LocalWaterRepository(),
    );

    final entry = await repository.addEntry(
      amountMl: 300,
      dateTime: DateTime(2026, 12, 11),
    );
    await repository.updateEntry(entry.copyWith(amountMl: 400));
    expect((await repository.getEntries()).single.amountMl, 400);

    await repository.deleteEntry(entry.id);
    expect(await repository.getEntries(), isEmpty);
    // Only the add reached the API: there is no update endpoint, and the app
    // holds no server id to delete by.
    expect(calls.requests.length, 1);
  });
}
