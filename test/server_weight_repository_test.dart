import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/api/api_client.dart';
import 'package:healthylife/services/api/api_config.dart';
import 'package:healthylife/services/api/api_sync.dart';
import 'package:healthylife/services/api/server_weight_repository.dart';
import 'package:healthylife/services/auth_service.dart';
import 'package:healthylife/services/local_weight_repository.dart';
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

  test('a new measurement is saved on the device and posted to the API', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();
    final ServerWeightRepository repository = ServerWeightRepository(
      local: LocalWeightRepository(),
    );

    await repository.addEntry(weightKg: 82.5, recordedAt: DateTime(2026, 12, 11));

    expect((await repository.getEntries()).single.weightKg, 82.5);
    expect(calls.requests.length, 1);
    expect(calls.requests.single.method, 'POST');
    expect(calls.requests.single.url.path, '/api/weight');
    expect(jsonDecode(calls.requests.single.body), <String, double>{
      'weightKg': 82.5,
    });
  });

  test('a weight outside the API range is kept on the device', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();
    final ServerWeightRepository repository = ServerWeightRepository(
      local: LocalWeightRepository(),
    );

    // 25 kg is a weight the app accepts and the API does not (its minimum is
    // 30).
    await repository.addEntry(weightKg: 25, recordedAt: DateTime(2026, 12, 11));

    expect((await repository.getEntries()).single.weightKg, 25);
    expect(calls.requests, isEmpty);
  });

  test('with nobody signed in nothing is sent', () async {
    AuthService.instance = _FakeAuth(null);
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();
    final ServerWeightRepository repository = ServerWeightRepository(
      local: LocalWeightRepository(),
    );

    await repository.addEntry(weightKg: 80, recordedAt: DateTime(2026, 12, 11));

    expect((await repository.getEntries()).length, 1);
    expect(calls.requests, isEmpty);
  });

  test('a refused send keeps the measurement on the device', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync(status: 500);
    final ServerWeightRepository repository = ServerWeightRepository(
      local: LocalWeightRepository(),
    );

    await repository.addEntry(weightKg: 78, recordedAt: DateTime(2026, 12, 11));

    expect((await repository.getEntries()).single.weightKg, 78);
  });

  test('the graph, the edits, the deletes and the target stay on the device', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();
    final ServerWeightRepository repository = ServerWeightRepository(
      local: LocalWeightRepository(),
    );

    final entry = await repository.addEntry(
      weightKg: 90,
      recordedAt: DateTime(2026, 12, 10),
    );
    await repository.updateEntry(entry.copyWith(weightKg: 89.5));
    expect((await repository.getEntries()).single.weightKg, 89.5);

    await repository.setTargetWeightKg(80);
    expect(await repository.getTargetWeightKg(), 80);

    await repository.deleteEntry(entry.id);
    expect(await repository.getEntries(), isEmpty);

    // Only the add reached the API: there is no update, delete or target
    // endpoint.
    expect(calls.requests.length, 1);
  });
}
