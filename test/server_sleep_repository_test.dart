import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/sleep_record.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/api/api_client.dart';
import 'package:healthylife/services/api/api_config.dart';
import 'package:healthylife/services/api/api_sync.dart';
import 'package:healthylife/services/api/server_sleep_repository.dart';
import 'package:healthylife/services/auth_service.dart';
import 'package:healthylife/services/local_sleep_repository.dart';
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

  ApiSync sync({int status = 200}) => ApiSync(
    client: ApiClient(
      config: _config,
      httpClient: MockClient((http.Request request) async {
        requests.add(request);
        return http.Response(
          jsonEncode(<String, Object?>{'succeeded': true}),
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

  test('a new night is saved on the device and posted to the API', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();
    final ServerSleepRepository repository = ServerSleepRepository(
      local: LocalSleepRepository(),
    );

    await repository.addRecord(
      startAt: DateTime(2026, 12, 10, 23, 30),
      wakeUpAt: DateTime(2026, 12, 11, 7),
      quality: SleepQuality.good,
      notes: 'Woke up once',
    );

    expect((await repository.getRecords()).length, 1);

    expect(calls.requests.length, 1);
    expect(calls.requests.single.method, 'POST');
    expect(calls.requests.single.url.path, '/api/Sleep');
    final Map<String, dynamic> body =
        jsonDecode(calls.requests.single.body) as Map<String, dynamic>;
    expect(body['sleepDate'], startsWith('2026-12-10T00:00:00'));
    expect(body['bedtime'], '23:30:00');
    expect(body['wakeTime'], '07:00:00');
    expect(body['quality'], 3);
    // The note has no field in LogSleepDto, so it stays on the device.
    expect(body.containsKey('notes'), isFalse);
  });

  test('the quality scale matches the API: 1 poor to 4 excellent', () {
    expect(ServerSleepRepository.qualityValue(SleepQuality.poor), 1);
    expect(ServerSleepRepository.qualityValue(SleepQuality.fair), 2);
    expect(ServerSleepRepository.qualityValue(SleepQuality.good), 3);
    expect(ServerSleepRepository.qualityValue(SleepQuality.excellent), 4);
  });

  test('a night recorded before midnight is filed under its own day', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();
    final ServerSleepRepository repository = ServerSleepRepository(
      local: LocalSleepRepository(),
    );

    await repository.addRecord(
      startAt: DateTime(2026, 12, 9, 22, 15),
      wakeUpAt: DateTime(2026, 12, 10, 6, 45),
      quality: SleepQuality.fair,
      notes: '',
    );

    final Map<String, dynamic> body =
        jsonDecode(calls.requests.single.body) as Map<String, dynamic>;
    expect(body['sleepDate'], startsWith('2026-12-09'));
    expect(body['bedtime'], '22:15:00');
    expect(body['wakeTime'], '06:45:00');
  });

  test('with nobody signed in the night stays on the device', () async {
    AuthService.instance = _FakeAuth(null);
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();
    final ServerSleepRepository repository = ServerSleepRepository(
      local: LocalSleepRepository(),
    );

    await repository.addRecord(
      startAt: DateTime(2026, 12, 10, 23),
      wakeUpAt: DateTime(2026, 12, 11, 7),
      quality: SleepQuality.good,
      notes: '',
    );

    expect((await repository.getRecords()).length, 1);
    expect(calls.requests, isEmpty);
  });

  test('a refused night is kept: the record is never lost to the network', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync(status: 500);
    final ServerSleepRepository repository = ServerSleepRepository(
      local: LocalSleepRepository(),
    );

    await repository.addRecord(
      startAt: DateTime(2026, 12, 10, 23),
      wakeUpAt: DateTime(2026, 12, 11, 7),
      quality: SleepQuality.good,
      notes: '',
    );

    expect((await repository.getRecords()).length, 1);
  });

  test('edits, deletes and the goal stay on the device', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();
    final ServerSleepRepository repository = ServerSleepRepository(
      local: LocalSleepRepository(),
    );

    final SleepRecord record = await repository.addRecord(
      startAt: DateTime(2026, 12, 10, 23),
      wakeUpAt: DateTime(2026, 12, 11, 7),
      quality: SleepQuality.good,
      notes: 'first',
    );
    await repository.updateRecord(
      SleepRecord(
        id: record.id,
        startAt: record.startAt,
        wakeUpAt: record.wakeUpAt,
        quality: SleepQuality.poor,
        notes: 'changed',
        createdAt: record.createdAt,
        updatedAt: record.updatedAt,
      ),
    );
    expect((await repository.getRecordById(record.id))?.notes, 'changed');

    await repository.saveSleepGoalMinutes(450);
    expect(await repository.getSleepGoalMinutes(), 450);
    expect(await repository.hasCustomSleepGoal(), isTrue);

    await repository.deleteRecord(record.id);
    expect(await repository.getRecords(), isEmpty);

    // Only the add reached the API.
    expect(calls.requests.length, 1);
  });
}
