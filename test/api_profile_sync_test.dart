import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/api/api_client.dart';
import 'package:healthylife/services/api/api_config.dart';
import 'package:healthylife/services/api/api_profile_sync.dart';
import 'package:healthylife/services/api/api_sync.dart';
import 'package:healthylife/services/auth_service.dart';
import 'package:healthylife/services/profile_data_store.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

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

const ProfileData _fullProfile = ProfileData(
  fullName: 'Ahmed Abouzeid',
  phoneNumber: '01013540817',
  emailAddress: 'a@b.com',
  dateOfBirth: '06/05/2004',
  heightCm: 178,
  currentWeightKg: 82.5,
  targetWeightKg: 75,
  gender: 'male',
  activityLevel: 'moderate',
  goal: 'lose',
);

void main() {
  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    AccountScope.set(null);
    AuthService.instance = _FakeAuth(_account);
  });

  tearDown(() {
    AuthService.instance = LocalAuthService();
    ApiSync.instance = ApiSync();
    AccountScope.set(null);
  });

  test('the profile becomes the body UpdateProfileDto accepts', () {
    final Map<String, Object>? body = ApiProfileSync.profilePayload(
      _fullProfile,
    );

    expect(body, isNotNull);
    expect(body!['gender'], 1);
    expect(body['heightCm'], 178);
    expect(body['currentWeightKg'], 82.5);
    expect(body['targetWeightKg'], 75);
    expect(body['activityLevel'], 3);
    expect(body['goal'], 1);
    // The name, phone, email and date of birth have no field in the DTO.
    expect(body.containsKey('fullName'), isFalse);
    expect(body.containsKey('phoneNumber'), isFalse);
    expect(body.containsKey('email'), isFalse);
  });

  test('the app values are mapped in order', () {
    expect(ApiProfileSync.genderValue('female'), 2);
    expect(ApiProfileSync.genderValue('male'), 1);
    expect(ApiProfileSync.activityValue('low'), 1);
    expect(ApiProfileSync.activityValue('moderate'), 3);
    expect(ApiProfileSync.activityValue('high'), 4);
    expect(ApiProfileSync.goalValue('lose'), 1);
    expect(ApiProfileSync.goalValue('maintain'), 2);
    expect(ApiProfileSync.goalValue('gain'), 3);
    expect(ApiProfileSync.genderValue('other'), isNull);
  });

  test('a profile the API cannot take is not sent', () {
    expect(
      ApiProfileSync.profilePayload(
        const ProfileData(
          fullName: 'Ahmed',
          phoneNumber: '0101',
          emailAddress: 'a@b.com',
          dateOfBirth: '06/05/2004',
          heightCm: 178,
          targetWeightKg: 75,
          gender: 'male',
        ),
      ),
      isNull,
    );
    expect(
      ApiProfileSync.profilePayload(
        const ProfileData(
          fullName: 'Ahmed',
          phoneNumber: '0101',
          emailAddress: 'a@b.com',
          dateOfBirth: '06/05/2004',
          heightCm: 20,
          targetWeightKg: 75,
          gender: 'male',
          activityLevel: 'low',
          goal: 'gain',
        ),
      ),
      isNull,
    );
  });

  test('saving the profile on the device sends it to PUT /api/Profile', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();

    await ProfileDataStore.save(_fullProfile);

    expect(calls.requests.length, 1);
    expect(calls.requests.single.method, 'PUT');
    expect(calls.requests.single.url.path, '/api/Profile');
    final Map<String, dynamic> body =
        jsonDecode(calls.requests.single.body) as Map<String, dynamic>;
    expect(body['gender'], 1);
    expect(body['activityLevel'], 3);
    expect(body['goal'], 1);
    expect(body['heightCm'], 178);
  });

  test('the device record is saved even when the server refuses it', () async {
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync(status: 500);

    await ProfileDataStore.save(_fullProfile);

    final ProfileData? stored = await ProfileDataStore.load();
    expect(stored?.fullName, 'Ahmed Abouzeid');
    expect(stored?.heightCm, 178);
    expect(calls.requests.length, 1);
  });

  test('with nobody signed in the profile stays on the device', () async {
    AuthService.instance = _FakeAuth(null);
    final _Calls calls = _Calls();
    ApiSync.instance = calls.sync();

    await ProfileDataStore.save(_fullProfile);

    expect(calls.requests, isEmpty);
    expect((await ProfileDataStore.load())?.targetWeightKg, 75);
  });
}
