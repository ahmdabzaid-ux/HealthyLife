import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/cardio_session.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/api/api_client.dart';
import 'package:healthylife/services/api/api_config.dart';
import 'package:healthylife/services/api/api_sync.dart';
import 'package:healthylife/services/api/server_cardio_repository.dart';
import 'package:healthylife/services/auth_service.dart';
import 'package:healthylife/services/local_cardio_session_repository.dart';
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

int _nextId = 0;

CardioSession _session({required int minutes, DateTime? day}) {
  _nextId++;
  final DateTime at = day ?? DateTime.now();
  return CardioSession(
    id: 'session-$_nextId',
    activityId: 'running',
    activityTitleEn: 'Running',
    activityTitleAr: 'جري',
    minutes: minutes,
    recordedAt: at,
    met: 8,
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

  test('saving a session sends the day total to /api/Cardio/today', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();
    final ServerCardioRepository repository = ServerCardioRepository(
      local: LocalCardioSessionRepository(),
    );

    await repository.saveSession(_session(minutes: 30));

    expect((await repository.getSessions()).length, 1);
    expect(calls.requests.length, 1);
    expect(calls.requests.single.method, 'PUT');
    expect(calls.requests.single.url.path, '/api/Cardio/today');
    expect(jsonDecode(calls.requests.single.body), <String, int>{
      'durationMinutes': 30,
    });
  });

  test('a second session adds to the same day row', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();
    final ServerCardioRepository repository = ServerCardioRepository(
      local: LocalCardioSessionRepository(),
    );

    await repository.saveSession(_session(minutes: 30));
    await repository.saveSession(_session(minutes: 20));

    expect(calls.requests.length, 2);
    expect(jsonDecode(calls.requests.last.body), <String, int>{
      'durationMinutes': 50,
    });
  });

  test('deleting the last session clears the day on the server', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();
    final ServerCardioRepository repository = ServerCardioRepository(
      local: LocalCardioSessionRepository(),
    );

    final CardioSession session = _session(minutes: 45);
    await repository.saveSession(session);
    await repository.deleteSession(session.id);

    expect(calls.requests.last.method, 'DELETE');
    expect(calls.requests.last.url.path, '/api/Cardio/today');
    expect(await repository.getSessions(), isEmpty);
  });

  test('a total above the API maximum is not sent', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();
    final ServerCardioRepository repository = ServerCardioRepository(
      local: LocalCardioSessionRepository(),
    );

    await repository.saveSession(_session(minutes: 200));
    await repository.saveSession(_session(minutes: 200));

    // 400 minutes: the app keeps it, the API would refuse it.
    expect(await repository.totalMinutesFor(DateTime.now()), 400);
    expect(calls.requests.length, 1);
    expect(jsonDecode(calls.requests.single.body), <String, int>{
      'durationMinutes': 200,
    });
  });

  test('a session logged for another day stays on the device', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();
    final ServerCardioRepository repository = ServerCardioRepository(
      local: LocalCardioSessionRepository(),
    );

    await repository.saveSession(
      _session(minutes: 30, day: DateTime.now().subtract(const Duration(days: 3))),
    );

    expect((await repository.getSessions()).length, 1);
    expect(calls.requests, isEmpty);
  });

  test('with nobody signed in nothing is sent', () async {
    AuthService.instance = _FakeAuth(null);
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();
    final ServerCardioRepository repository = ServerCardioRepository(
      local: LocalCardioSessionRepository(),
    );

    await repository.saveSession(_session(minutes: 25));

    expect((await repository.getSessions()).length, 1);
    expect(calls.requests, isEmpty);
  });

  test('a refused send keeps the session on the device', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync(status: 500);
    final ServerCardioRepository repository = ServerCardioRepository(
      local: LocalCardioSessionRepository(),
    );

    await repository.saveSession(_session(minutes: 35));

    expect((await repository.getSessions()).length, 1);
    expect(calls.requests.length, 1);
  });
}
