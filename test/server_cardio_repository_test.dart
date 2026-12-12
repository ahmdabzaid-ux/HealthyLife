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
  _Calls({this.status = 200, this.data});

  final int status;
  final Object? data;
  final List<http.Request> requests = <http.Request>[];

  ApiSync sync() => ApiSync(
    client: ApiClient(
      config: _config,
      httpClient: MockClient((http.Request request) async {
        requests.add(request);
        return http.Response(
          jsonEncode(<String, Object?>{
            'succeeded': status < 400,
            if (data != null) 'data': data,
          }),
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

CardioSession _session({
  int minutes = 30,
  String activityId = 'running',
  DateTime? day,
  double met = 8,
  double? distanceKm,
  int? calories,
  double? weightKg,
}) {
  _nextId++;
  final DateTime at = day ?? DateTime.now();
  return CardioSession(
    id: 'session-$_nextId',
    activityId: activityId,
    activityTitleEn: 'Running',
    activityTitleAr: 'جري',
    minutes: minutes,
    recordedAt: at,
    met: met,
    distanceKm: distanceKm,
    calories: calories,
    weightKg: weightKg,
  );
}

Map<String, Object?> _body(http.Request request) =>
    jsonDecode(request.body) as Map<String, Object?>;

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

  test('a session is saved on the device and posted as its own session', () async {
    final _Calls calls = _Calls(data: <String, Object?>{'id': 7});
    ApiSync.instance = calls.sync();
    final ServerCardioRepository repository = ServerCardioRepository(
      local: LocalCardioSessionRepository(),
    );

    final CardioSession session = _session(
      minutes: 30,
      distanceKm: 5.2,
      calories: 310,
      weightKg: 80,
    );
    await repository.saveSession(session);

    expect((await repository.getSessions()).length, 1);
    expect(calls.requests.length, 1);
    expect(calls.requests.single.method, 'POST');
    expect(calls.requests.single.url.path, '/api/Cardio');
    expect(_body(calls.requests.single), <String, Object?>{
      'activityType': 'outdoor',
      'durationMinutes': 30,
      'performedAt': session.recordedAt.toUtc().toIso8601String(),
      'activityId': 'running',
      'met': 8.0,
      'distanceKm': 5.2,
      'calories': 310,
      'weightKg': 80.0,
    });
  });

  test('an edited session replaces the whole session on the server', () async {
    final _Calls calls = _Calls(data: <String, Object?>{'id': 7});
    ApiSync.instance = calls.sync();
    final ServerCardioRepository repository = ServerCardioRepository(
      local: LocalCardioSessionRepository(),
    );

    final CardioSession session = _session(minutes: 30, calories: 300);
    await repository.saveSession(session);
    await repository.saveSession(session.copyWith(minutes: 45, calories: 450));

    expect(calls.requests.length, 2);
    expect(calls.requests.last.method, 'PUT');
    expect(calls.requests.last.url.path, '/api/Cardio/7');
    final Map<String, Object?> body = _body(calls.requests.last);
    expect(body['durationMinutes'], 45);
    expect(body['calories'], 450);
    // PUT replaces the session, so the fields that did not change go too.
    expect(body['activityId'], 'running');
    expect(body['activityType'], 'outdoor');
    expect(body['met'], 8.0);
    expect(body.containsKey('performedAt'), isTrue);
    expect((await repository.getSessions()).length, 1);
  });

  test('deleting a session deletes it on the server by id', () async {
    final _Calls calls = _Calls(data: <String, Object?>{'id': 7});
    ApiSync.instance = calls.sync();
    final ServerCardioRepository repository = ServerCardioRepository(
      local: LocalCardioSessionRepository(),
    );

    final CardioSession session = _session(minutes: 45);
    await repository.saveSession(session);
    await repository.deleteSession(session.id);

    expect(calls.requests.last.method, 'DELETE');
    expect(calls.requests.last.url.path, '/api/Cardio/7');
    expect(await repository.getSessions(), isEmpty);
  });

  test('an exercise the API does not know stays on the device', () async {
    final _Calls calls = _Calls(data: <String, Object?>{'id': 7});
    ApiSync.instance = calls.sync();
    final ServerCardioRepository repository = ServerCardioRepository(
      local: LocalCardioSessionRepository(),
    );

    await repository.saveSession(_session(activityId: 'not-in-catalogue'));

    expect((await repository.getSessions()).length, 1);
    expect(calls.requests, isEmpty);
  });

  test('a session longer than the API maximum is not sent', () async {
    final _Calls calls = _Calls(data: <String, Object?>{'id': 7});
    ApiSync.instance = calls.sync();
    final ServerCardioRepository repository = ServerCardioRepository(
      local: LocalCardioSessionRepository(),
    );

    await repository.saveSession(_session(minutes: 900));

    expect((await repository.getSessions()).length, 1);
    expect(calls.requests, isEmpty);
  });

  test('the session body only carries the numbers it has', () async {
    final Map<String, Object>? body = ServerCardioRepository.sessionBody(
      _session(minutes: 20, met: 0),
    );

    expect(body, isNotNull);
    expect(body!.containsKey('met'), isFalse);
    expect(body.containsKey('distanceKm'), isFalse);
    expect(body.containsKey('calories'), isFalse);
    expect(body.containsKey('weightKg'), isFalse);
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
    final _Calls calls = _Calls(status: 500);
    ApiSync.instance = calls.sync();
    final ServerCardioRepository repository = ServerCardioRepository(
      local: LocalCardioSessionRepository(),
    );

    await repository.saveSession(_session(minutes: 35));

    expect((await repository.getSessions()).length, 1);
    expect(calls.requests.length, 1);
  });
}
