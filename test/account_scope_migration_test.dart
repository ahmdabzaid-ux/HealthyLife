import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AccountScope.set(null);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
  });

  tearDown(() => AccountScope.set(null));

  group('key scoping', () {
    test('nothing is scoped before an account signs in', () {
      expect(AccountScope.isScoped, isFalse);
      expect(AccountScope.accountId, isNull);
      expect(AccountScope.id, 'guest');
      expect(AccountScope.key('healthylife.water.entries.v1'), 'healthylife.water.entries.v1');
    });

    test('a signed-in account owns every key it writes', () {
      AccountScope.set('acc_1');

      expect(AccountScope.isScoped, isTrue);
      expect(AccountScope.accountId, 'acc_1');
      expect(AccountScope.id, 'acc_1');
      expect(
        AccountScope.key('healthylife.water.entries.v1'),
        'healthylife.water.entries.v1@acc_1',
      );

      AccountScope.set(null);
      expect(AccountScope.key('healthylife.water.entries.v1'), 'healthylife.water.entries.v1');
    });

    test('the nutrition prefix keeps only safe characters', () {
      expect(
        AccountScope.nutritionPrefix('acc_1'),
        'healthylife_nutrition_acc_1_',
      );
      expect(
        AccountScope.nutritionPrefix('acc 1/2'),
        'healthylife_nutrition_acc_1_2_',
      );
      expect(
        AccountScope.nutritionPrefix('a.b@c'),
        'healthylife_nutrition_a_b_c_',
      );
      expect(AccountScope.guestNutritionPrefix, 'healthylife_nutrition_guest_');
    });
  });

  group('claimLegacyData', () {
    test('moves every kind of pre-account value to the first account', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'healthylife.water.entries.v1': '[]',
        'healthylife.sleep.records.v1': '[]',
        'healthylife_profile_full_name': 'Ahmed',
        'healthylife_notification_water': true,
        'healthylife_settings_theme': 'dark',
        'demo_profile_complete': true,
        'healthylife.water.goalMl.v1': 2000,
        'healthylife.sleep.quality.v1': 3.5,
        'healthylife.workouts.days': <String>['push', 'pull'],
        'unrelated.key': 'keep me',
      });

      await AccountScope.claimLegacyData('acc_1');

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('healthylife.water.entries.v1@acc_1'), '[]');
      expect(prefs.getString('healthylife.sleep.records.v1@acc_1'), '[]');
      expect(prefs.getString('healthylife_profile_full_name@acc_1'), 'Ahmed');
      expect(prefs.getBool('healthylife_notification_water@acc_1'), isTrue);
      expect(prefs.getString('healthylife_settings_theme@acc_1'), 'dark');
      expect(prefs.getBool('demo_profile_complete@acc_1'), isTrue);
      expect(prefs.getInt('healthylife.water.goalMl.v1@acc_1'), 2000);
      expect(prefs.getDouble('healthylife.sleep.quality.v1@acc_1'), 3.5);
      expect(prefs.getStringList('healthylife.workouts.days@acc_1'), <String>[
        'push',
        'pull',
      ]);

      // The shared, unowned copies are gone so they cannot leak into the next
      // account on this device.
      expect(prefs.containsKey('healthylife.water.entries.v1'), isFalse);
      expect(prefs.containsKey('healthylife_profile_full_name'), isFalse);
      expect(prefs.containsKey('demo_profile_complete'), isFalse);

      // Anything that was never app data is left alone.
      expect(prefs.getString('unrelated.key'), 'keep me');
    });

    test('the old nutrition list lands under the account prefix', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'healthylife_nutrition_local_demo_user_entries': '[]',
        'healthylife_nutrition_local_demo_user_goals': '[]',
      });

      await AccountScope.claimLegacyData('acc_1');

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String prefix = AccountScope.nutritionPrefix('acc_1');
      expect(prefs.getString('${prefix}entries'), '[]');
      expect(prefs.getString('${prefix}goals'), '[]');
      expect(
        prefs.containsKey('healthylife_nutrition_local_demo_user_entries'),
        isFalse,
      );
    });

    test('the claim happens once, for the first account only', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'healthylife.water.entries.v1': '[]',
      });

      await AccountScope.claimLegacyData('acc_1');
      await AccountScope.claimLegacyData('acc_2');

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('healthylife.water.entries.v1@acc_1'), isTrue);
      expect(prefs.containsKey('healthylife.water.entries.v1@acc_2'), isFalse);
    });

    test('a second claim on the same account changes nothing', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'healthylife.water.entries.v1': '[]',
      });

      await AccountScope.claimLegacyData('acc_1');
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString('healthylife.water.entries.v1@acc_1', '[1]');

      await AccountScope.claimLegacyData('acc_1');

      expect(
        prefs.getString('healthylife.water.entries.v1@acc_1'),
        '[1]',
        reason: 'a repeated claim must not overwrite what the account has',
      );
    });

    test('a value the account already has is not overwritten', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'healthylife.water.entries.v1': 'legacy',
        'healthylife.water.entries.v1@acc_1': 'mine',
      });

      await AccountScope.claimLegacyData('acc_1');

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('healthylife.water.entries.v1@acc_1'), 'mine');
      // The old copy stays where it is rather than being lost.
      expect(prefs.getString('healthylife.water.entries.v1'), 'legacy');
    });

    test('a key that already belongs to an account is not claimed', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'healthylife.water.entries.v1@acc_old': '[]',
      });

      await AccountScope.claimLegacyData('acc_1');

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('healthylife.water.entries.v1@acc_old'), '[]');
      expect(prefs.containsKey('healthylife.water.entries.v1@acc_old@acc_1'), isFalse);
    });

    test('a value written after the claim is not handed to a later account',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});

      await AccountScope.claimLegacyData('acc_1');
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString('healthylife.water.entries.v1', 'late');

      await AccountScope.claimLegacyData('acc_2');

      expect(prefs.getString('healthylife.water.entries.v1'), 'late');
      expect(prefs.containsKey('healthylife.water.entries.v1@acc_2'), isFalse);
    });

    test('an empty store is still marked as claimed', () async {
      await AccountScope.claimLegacyData('acc_1');

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('healthylife.legacy_data_claimed.v1'), isTrue);
    });
  });
}
