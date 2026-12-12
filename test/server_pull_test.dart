import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/cardio_session.dart';
import 'package:healthylife/models/sleep_record.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/api/api_client.dart';
import 'package:healthylife/services/api/api_config.dart';
import 'package:healthylife/services/api/api_sync.dart';
import 'package:healthylife/services/api/server_pull.dart';
import 'package:healthylife/services/auth_service.dart';
import 'package:healthylife/services/local_cardio_session_repository.dart';
import 'package:healthylife/services/local_sleep_repository.dart';
import 'package:healthylife/services/local_water_repository.dart';
import 'package:healthylife/services/local_weight_repository.dart';
import 'package:healthylife/services/profile_data_store.dart';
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
  Future<AuthResult> verifyRegistrationOtp({
    required String email,
    required String otp,
  }) async => const AuthResult(ok: false);

  @override
  Future<AuthResult> resendRegistrationOtp({required String email}) async =>
      const AuthResult(ok: false);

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

http.Response _ok(Object? data) => http.Response(
  jsonEncode(<String, Object?>{
    'succeeded': true,
    'message': 'تمت العملية بنجاح',
    'error': null,
    'data': data,
  }),
  200,
  headers: <String, String>{'content-type': 'application/json; charset=utf-8'},
);

/// A stand-in backend holding one answer per path.
class _Server {
  _Server();

  Map<String, http.Response> responses = <String, http.Response>{};
  final List<http.Request> requests = <http.Request>[];

  ApiClient get client => ApiClient(
    config: _config,
    httpClient: MockClient((http.Request request) async {
      requests.add(request);
      return responses[request.url.path] ?? _ok(null);
    }),
  );
}

Map<String, Object?> _waterEntry(int id, int amountMl, DateTime at) =>
    <String, Object?>{
      'id': id,
      'amountMl': amountMl,
      'recordedAt': at.toUtc().toIso8601String(),
      'time': '09:00',
    };

ServerPull _pull(_Server server) => ServerPull(
  client: server.client,
  water: LocalWaterRepository(),
  sleep: LocalSleepRepository(),
  weight: LocalWeightRepository(),
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SecureStore.instance = InMemorySecureStore();
    AccountScope.set(null);
    AuthService.instance = _FakeAuth(_account);
    // The profile write at the end of a pull must not reach a real server.
    ApiSync.instance = ApiSync(
      client: ApiClient(
        config: _config,
        httpClient: MockClient(
          (http.Request request) async => _ok(<String, Object?>{}),
        ),
      ),
    );
  });

  tearDown(() {
    AuthService.instance = LocalAuthService();
    ApiSync.instance = ApiSync();
    AccountScope.set(null);
  });

  test('water rows come in once and are not added twice', () async {
    final _Server server = _Server();
    final DateTime at = DateTime(2026, 12, 11, 9);
    server.responses['/api/Water/today'] = _ok(<String, Object?>{
      'goalMl': 2000,
      'totalMl': 750,
      'entries': <Object?>[_waterEntry(1, 500, at), _waterEntry(2, 250, at)],
    });

    final ServerPull pull = _pull(server);
    final PullReport first = await pull.pullAll();

    expect(first.waterEntries, 2);
    expect(first.isComplete, isTrue);
    final entries = await LocalWaterRepository().getEntries();
    expect(entries.length, 2);
    expect(entries.map((e) => e.amountMl).toSet(), <int>{500, 250});

    final PullReport second = await pull.pullAll();
    expect(second.waterEntries, 0);
    expect((await LocalWaterRepository().getEntries()).length, 2);
  });

  test('a drink the device already logged is matched, not doubled', () async {
    final _Server server = _Server();
    final DateTime at = DateTime(2026, 12, 11, 9);
    AccountScope.set(null);
    await LocalWaterRepository().addEntry(amountMl: 500, dateTime: at);
    server.responses['/api/Water/today'] = _ok(<String, Object?>{
      'goalMl': 2000,
      'entries': <Object?>[_waterEntry(7, 500, at)],
    });

    final PullReport report = await _pull(server).pullAll();

    expect(report.waterEntries, 0);
    expect((await LocalWaterRepository().getEntries()).length, 1);
  });

  test('the goal fills a gap and never overwrites the device', () async {
    final _Server server = _Server();
    server.responses['/api/Water/today'] = _ok(<String, Object?>{
      'goalMl': 2000,
      'entries': <Object?>[],
    });

    await _pull(server).pullAll();
    expect(await LocalWaterRepository().getDailyGoalMl(), 2000);

    await LocalWaterRepository().setDailyGoalMl(1500);
    await _pull(server).pullAll();
    expect(await LocalWaterRepository().getDailyGoalMl(), 1500);
  });

  test('a night comes in with its own times and quality', () async {
    final _Server server = _Server();
    server.responses['/api/Sleep'] = _ok(<Object?>[
      <String, Object?>{
        'id': 5,
        'sleepDate': '2026-12-10',
        'bedtime': '23:30',
        'wakeTime': '07:00',
        'quality': 4,
        'note': 'quiet night',
      },
    ]);

    final PullReport report = await _pull(server).pullAll();

    expect(report.sleepNights, 1);
    final records = await LocalSleepRepository().getRecords();
    expect(records.length, 1);
    final SleepRecord record = records.single;
    expect(record.startAt, DateTime(2026, 12, 10, 23, 30));
    expect(record.wakeUpAt, DateTime(2026, 12, 11, 7));
    // 4 is Excellent on the API's scale.
    expect(record.quality, SleepQuality.excellent);
    expect(record.notes, 'quiet night');

    expect((await _pull(server).pullAll()).sleepNights, 0);
    expect((await LocalSleepRepository().getRecords()).length, 1);
  });

  test('a night logged here is matched, not doubled', () async {
    final _Server server = _Server();
    await LocalSleepRepository().addRecord(
      startAt: DateTime(2026, 12, 10, 23, 30),
      wakeUpAt: DateTime(2026, 12, 11, 7),
      quality: SleepQuality.good,
      notes: '',
    );
    server.responses['/api/Sleep'] = _ok(<Object?>[
      <String, Object?>{
        'id': 9,
        'sleepDate': '2026-12-10',
        'bedtime': '23:30',
        'wakeTime': '07:00',
        'quality': 3,
      },
    ]);

    final PullReport report = await _pull(server).pullAll();

    expect(report.sleepNights, 0);
    expect((await LocalSleepRepository().getRecords()).length, 1);
  });

  test('weigh-ins come in once', () async {
    final _Server server = _Server();
    server.responses['/api/weight'] = _ok(<Object?>[
      <String, Object?>{
        'id': 3,
        'weightKg': 82.5,
        'recordedAt': DateTime(2026, 12, 10, 7).toUtc().toIso8601String(),
      },
      <String, Object?>{
        'id': 4,
        'weightKg': 82.0,
        'recordedAt': DateTime(2026, 12, 11, 7).toUtc().toIso8601String(),
      },
    ]);

    final ServerPull pull = _pull(server);
    expect((await pull.pullAll()).weights, 2);
    expect((await LocalWeightRepository().getEntries()).length, 2);

    expect((await pull.pullAll()).weights, 0);
    expect((await LocalWeightRepository().getEntries()).length, 2);
  });

  test('the profile only fills the gaps', () async {
    final _Server server = _Server();
    await ProfileDataStore.save(
      const ProfileData(
        fullName: 'Ahmed',
        phoneNumber: '',
        emailAddress: '',
        dateOfBirth: '',
        heightCm: 178,
      ),
    );
    server.responses['/api/Profile'] = _ok(<String, Object?>{
      'fullName': 'Ahmed Abouzeid',
      'phoneNumber': '01013540817',
      'email': 'a@b.com',
      'dateOfBirth': '2004-05-06T00:00:00',
      'gender': 'Male',
      'heightCm': 180,
      'currentWeightKg': 82.5,
      'targetWeightKg': 75,
      'activityLevel': 3,
      'goal': 1,
    });

    final PullReport report = await _pull(server).pullAll();

    expect(report.profileFilled, isTrue);
    final ProfileData profile = await ProfileDataStore.load();
    // The device keeps what the user entered...
    expect(profile.fullName, 'Ahmed');
    expect(profile.heightCm, 178);
    // ...and gains what it was missing.
    expect(profile.phoneNumber, '01013540817');
    expect(profile.emailAddress, 'a@b.com');
    expect(profile.gender, 'male');
    expect(profile.targetWeightKg, 75);
    expect(profile.currentWeightKg, 82.5);
    expect(profile.activityLevel, 'moderate');
    expect(profile.goal, 'lose');
  });

  test('a module that fails leaves the device alone and is named', () async {
    final _Server server = _Server();
    server.responses['/api/Water/today'] = http.Response('', 500);
    server.responses['/api/Sleep'] = _ok(<Object?>[]);

    final PullReport report = await _pull(server).pullAll();

    expect(report.isComplete, isFalse);
    expect(report.failed, <String>['water']);
    expect(await LocalWaterRepository().getEntries(), isEmpty);
  });

  test('with nobody signed in nothing is requested', () async {
    AuthService.instance = _FakeAuth(null);
    final _Server server = _Server();

    final PullReport report = await _pull(server).pullAll();

    expect(server.requests, isEmpty);
    expect(report.added, 0);
  });

  test('cardio sessions come in with their activity and calories', () async {
    final _Server server = _Server();
    final DateTime at = DateTime(2026, 12, 11, 18, 30);
    server.responses['/api/Cardio'] = _ok(<Object?>[
      <String, Object?>{
        'id': 11,
        'activityType': 'outdoor',
        'activityId': 'running',
        'durationMinutes': 35,
        'met': 8.0,
        'weightKg': 80.0,
        'distanceKm': 4.5,
        'calories': 330,
        'performedAt': at.toUtc().toIso8601String(),
      },
    ]);

    final ServerPull pull = _pull(server);
    final PullReport first = await pull.pullAll();

    expect(first.cardioSessions, 1);
    final List<CardioSession> sessions =
        await LocalCardioSessionRepository().getSessions();
    expect(sessions.length, 1);
    expect(sessions.single.activityId, 'running');
    expect(sessions.single.minutes, 35);
    expect(sessions.single.met, 8.0);
    expect(sessions.single.weightKg, 80.0);
    expect(sessions.single.calories, 330);
    expect(sessions.single.distanceKm, 4.5);
    expect(sessions.single.activityTitleEn, 'Outdoor run');
    expect(sessions.single.recordedAt, at);

    final PullReport second = await pull.pullAll();
    expect(second.cardioSessions, 0);
    expect((await LocalCardioSessionRepository().getSessions()).length, 1);
  });

  test('a session already on the device is matched, not doubled', () async {
    final _Server server = _Server();
    final DateTime at = DateTime(2026, 12, 11, 7);
    await LocalCardioSessionRepository().saveSession(
      CardioSession(
        id: 'local-1',
        activityId: 'walking',
        activityTitleEn: 'Walking',
        activityTitleAr: 'مشي',
        minutes: 20,
        recordedAt: at,
        met: 3.5,
      ),
    );
    server.responses['/api/Cardio'] = _ok(<Object?>[
      <String, Object?>{
        'id': 12,
        'activityType': 'outdoor',
        'activityId': 'walking',
        'durationMinutes': 20,
        'met': 3.5,
        'performedAt': at.toUtc().toIso8601String(),
      },
    ]);

    final PullReport report = await _pull(server).pullAll();

    expect(report.cardioSessions, 0);
    final List<CardioSession> sessions =
        await LocalCardioSessionRepository().getSessions();
    expect(sessions.length, 1);
    expect(sessions.single.id, 'local-1');
  });
}
