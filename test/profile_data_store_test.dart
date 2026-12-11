import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/profile_data_store.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The profile record: what it trims, what it keeps per account, the legacy
/// keys it moves out of plain preferences, and what it does with a broken one.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    SecureStore.instance = InMemorySecureStore();
    AccountScope.set(null);
  });

  test('a fresh install has an empty profile', () async {
    final ProfileData profile = await ProfileDataStore.load();

    expect(profile.fullName, '');
    expect(profile.heightCm, isNull);
  });

  test('what is saved is what comes back, trimmed', () async {
    await ProfileDataStore.save(
      const ProfileData(
        fullName: '  Ahmed Abouzeid  ',
        phoneNumber: ' 01013540817 ',
        emailAddress: ' ahmed@example.com ',
        dateOfBirth: ' 06/05/2004 ',
        heightCm: 178,
        currentWeightKg: 72,
        targetWeightKg: 68,
        gender: 'male',
        activityLevel: 'moderate',
        goal: 'lose',
      ),
    );

    final ProfileData profile = await ProfileDataStore.load();

    expect(profile.fullName, 'Ahmed Abouzeid');
    expect(profile.phoneNumber, '01013540817');
    expect(profile.emailAddress, 'ahmed@example.com');
    expect(profile.dateOfBirth, '06/05/2004');
    expect(profile.heightCm, 178);
    expect(profile.gender, 'male');
  });

  test('a zero or negative measurement is dropped instead of stored', () async {
    await ProfileDataStore.save(
      const ProfileData(
        fullName: 'Ahmed',
        phoneNumber: '',
        emailAddress: '',
        dateOfBirth: '',
        heightCm: -5,
        currentWeightKg: 0,
        targetWeightKg: 900,
      ),
    );

    final ProfileData profile = await ProfileDataStore.load();

    expect(profile.heightCm, isNull);
    expect(profile.currentWeightKg, isNull);
    // The store has no upper bound of its own; the range is enforced by the
    // form that asks for the numbers, so a large value is kept as given.
    expect(profile.targetWeightKg, 900);
  });

  test('body metrics are added without touching the name', () async {
    await ProfileDataStore.save(
      const ProfileData(
        fullName: 'Ahmed',
        phoneNumber: '01013540817',
        emailAddress: 'ahmed@example.com',
        dateOfBirth: '06/05/2004',
      ),
    );

    final ProfileData updated = await ProfileDataStore.saveBodyMetrics(
      heightCm: 180,
      currentWeightKg: 75,
      targetWeightKg: 70,
      gender: 'male',
      activityLevel: 'high',
      goal: 'gain',
    );

    expect(updated.fullName, 'Ahmed');
    expect(updated.phoneNumber, '01013540817');
    expect(updated.heightCm, 180);
    expect(updated.goal, 'gain');

    final ProfileData stored = await ProfileDataStore.load();
    expect(stored.currentWeightKg, 75);
    expect(stored.activityLevel, 'high');
  });

  test('an empty optional value clears the stored one', () async {
    await ProfileDataStore.saveBodyMetrics(
      heightCm: 180,
      currentWeightKg: 75,
      targetWeightKg: 70,
      gender: 'male',
      activityLevel: 'high',
      goal: 'gain',
    );

    final ProfileData cleared = await ProfileDataStore.saveBodyMetrics(
      heightCm: 180,
      currentWeightKg: 75,
      targetWeightKg: 70,
      gender: 'male',
    );

    expect(cleared.activityLevel, isNull);
    expect(cleared.goal, isNull);
  });

  test('a profile written by an older build is moved into the secure store', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'healthylife_profile_full_name': 'Old Name',
      'healthylife_profile_phone_number': '01000000000',
      'healthylife_profile_height_cm': 170.0,
    });

    final ProfileData migrated = await ProfileDataStore.load();

    expect(migrated.fullName, 'Old Name');
    expect(migrated.heightCm, 170);

    final SharedPreferences preferences = await SharedPreferences.getInstance();
    expect(
      preferences.containsKey('healthylife_profile_full_name'),
      isFalse,
      reason: 'the plain copy is removed once it is moved',
    );
    expect((await ProfileDataStore.load()).fullName, 'Old Name');
  });

  test('a record that is not valid json reads as an empty profile', () async {
    await SecureStore.instance.write(
      AccountScope.key('healthylife_profile.record.v1'),
      'not json',
    );

    final ProfileData profile = await ProfileDataStore.load();

    expect(profile.fullName, '');
  });

  test('a record that is not a map reads as an empty profile', () async {
    await SecureStore.instance.write(
      AccountScope.key('healthylife_profile.record.v1'),
      jsonEncode(<String>['nope']),
    );

    expect((await ProfileDataStore.load()).fullName, '');
  });

  test('two accounts keep their own profile', () async {
    AccountScope.set('account-a');
    await ProfileDataStore.save(
      const ProfileData(
        fullName: 'Account A',
        phoneNumber: '',
        emailAddress: '',
        dateOfBirth: '',
      ),
    );

    AccountScope.set('account-b');
    await ProfileDataStore.save(
      const ProfileData(
        fullName: 'Account B',
        phoneNumber: '',
        emailAddress: '',
        dateOfBirth: '',
      ),
    );

    expect((await ProfileDataStore.load()).fullName, 'Account B');

    AccountScope.set('account-a');
    expect((await ProfileDataStore.load()).fullName, 'Account A');
  });

  test('deleting an account removes only its profile', () async {
    AccountScope.set('account-a');
    await ProfileDataStore.save(
      const ProfileData(
        fullName: 'Account A',
        phoneNumber: '',
        emailAddress: '',
        dateOfBirth: '',
      ),
    );

    await ProfileDataStore.deleteForAccount('account-a');

    expect((await ProfileDataStore.load()).fullName, '');
  });
}
