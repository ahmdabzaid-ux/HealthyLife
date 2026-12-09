import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/local_nutrition_repository.dart';
import 'package:healthylife/services/profile_data_store.dart';
import 'package:healthylife/services/profile_photo_store.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/settings/unit_preferences.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    AccountScope.set(null);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
  });

  tearDown(() {
    AccountScope.set(null);
    SecureStore.instance = const PlatformSecureStore();
  });

  group('SerialQueue', () {
    test('the same key gives the same queue', () {
      expect(
        identical(SerialQueue.shared('sleep'), SerialQueue.shared('sleep')),
        isTrue,
      );
      expect(
        identical(SerialQueue.shared('sleep'), SerialQueue.shared('water')),
        isFalse,
      );
    });

    test('actions run one at a time in call order', () async {
      final SerialQueue queue = SerialQueue.shared('order_test');
      final List<String> log = <String>[];

      final Future<void> first = queue.run(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        log.add('first');
      });
      final Future<void> second = queue.run(() async => log.add('second'));
      await Future.wait(<Future<void>>[first, second]);

      expect(log, <String>['first', 'second']);
    });

    test('a failing action does not stop the next one', () async {
      final SerialQueue queue = SerialQueue.shared('failure_test');

      await expectLater(
        queue.run<void>(() async => throw StateError('boom')),
        throwsStateError,
      );
      expect(await queue.run<int>(() async => 7), 7);
    });
  });

  group('two repository instances', () {
    test(
      'writes through different instances do not overwrite each other',
      () async {
        final LocalNutritionRepository first = LocalNutritionRepository(
          storageScope: 'shared_instances',
        );
        final LocalNutritionRepository second = LocalNutritionRepository(
          storageScope: 'shared_instances',
        );
        final DateTime date = DateTime.now();

        await Future.wait(<Future<Object>>[
          first.addQuickCalories(
            caloriesKcal: 120,
            mealId: 'breakfast',
            date: date,
          ),
          second.addQuickCalories(
            caloriesKcal: 330,
            mealId: 'breakfast',
            date: date,
          ),
        ]);

        final entries = await first.getEntriesForDate(date);
        expect(entries.length, 2);
        expect(
          entries.map((entry) => entry.nutrientsSnapshot.caloriesKcal).toSet(),
          <double>{120, 330},
        );
      },
    );
  });

  group('AccountScope.deleteAccountData', () {
    test(
      'removes this account data and leaves the other account alone',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          'healthylife.water.entries.v1@acc_a': '[]',
          'healthylife.water.goals.v1@acc_a': '[]',
          'healthylife_profile_full_name@acc_a': 'Ahmed',
          'healthylife.water.entries.v1@acc_b': '[]',
          'healthylife_profile_full_name@acc_b': 'Sara',
          'healthylife.water.entries.v1': '[]',
          '${AccountScope.nutritionPrefix('acc_a')}entries': '[]',
          '${AccountScope.guestNutritionPrefix}entries': '[]',
          '${AccountScope.nutritionPrefix('acc_b')}entries': '[]',
        });
        PrefsCache.clear();

        await AccountScope.deleteAccountData('acc_a');

        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final Set<String> keys = prefs.getKeys();
        expect(keys.contains('healthylife.water.entries.v1@acc_a'), isFalse);
        expect(keys.contains('healthylife.water.goals.v1@acc_a'), isFalse);
        expect(keys.contains('healthylife_profile_full_name@acc_a'), isFalse);
        expect(
          keys.contains('${AccountScope.nutritionPrefix('acc_a')}entries'),
          isFalse,
        );
        expect(
          keys.contains('${AccountScope.guestNutritionPrefix}entries'),
          isFalse,
        );
        // Another account, and data that has no owner yet, stay.
        expect(keys.contains('healthylife.water.entries.v1@acc_b'), isTrue);
        expect(keys.contains('healthylife_profile_full_name@acc_b'), isTrue);
        expect(
          keys.contains('${AccountScope.nutritionPrefix('acc_b')}entries'),
          isTrue,
        );
        expect(keys.contains('healthylife.water.entries.v1'), isTrue);
      },
    );

    test('a key that merely ends with the account id is not touched', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'healthylife.other@acc_a': 'x',
        'healthylife.other@not_acc_a': 'y',
      });
      PrefsCache.clear();

      await AccountScope.deleteAccountData('acc_a');

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys().contains('healthylife.other@acc_a'), isFalse);
      expect(prefs.getKeys().contains('healthylife.other@not_acc_a'), isTrue);
    });
  });

  group('ProfileDataStore body metrics', () {
    test(
      'saves and loads height, weights, gender, activity and goal',
      () async {
        AccountScope.set('acc_profile');

        await ProfileDataStore.saveBodyMetrics(
          heightCm: 178.5,
          currentWeightKg: 82.4,
          targetWeightKg: 74,
          gender: 'male',
          activityLevel: 'moderate',
          goal: 'lose',
        );

        final ProfileData profile = await ProfileDataStore.load();
        expect(profile.heightCm, 178.5);
        expect(profile.currentWeightKg, 82.4);
        expect(profile.targetWeightKg, 74);
        expect(profile.gender, 'male');
        expect(profile.activityLevel, 'moderate');
        expect(profile.goal, 'lose');
        expect(profile.hasBodyMetrics, isTrue);
      },
    );

    test('an empty optional value clears the stored one', () async {
      AccountScope.set('acc_profile_clear');
      await ProfileDataStore.saveBodyMetrics(
        heightCm: 170,
        currentWeightKg: 70,
        targetWeightKg: 65,
        gender: 'female',
        activityLevel: 'high',
        goal: 'maintain',
      );

      await ProfileDataStore.saveBodyMetrics(
        heightCm: 170,
        currentWeightKg: 70,
        targetWeightKg: 65,
        gender: 'female',
        activityLevel: '',
      );

      final ProfileData profile = await ProfileDataStore.load();
      expect(profile.activityLevel, isNull);
      expect(profile.goal, isNull);
    });

    test('body metrics are stored per account', () async {
      AccountScope.set('acc_one');
      await ProfileDataStore.saveBodyMetrics(
        heightCm: 180,
        currentWeightKg: 90,
        targetWeightKg: 85,
        gender: 'male',
      );

      AccountScope.set('acc_two');
      final ProfileData profile = await ProfileDataStore.load();
      expect(profile.heightCm, isNull);
      expect(profile.hasBodyMetrics, isFalse);
    });
  });

  group('UnitPreferences', () {
    test('metric values pass through unchanged', () {
      const UnitPreferences metric = UnitPreferences(metric: true);
      expect(metric.toCentimeters(180), 180);
      expect(metric.toKilograms(75), 75);
      expect(metric.fromCentimeters(180), 180);
      expect(metric.fromKilograms(75), 75);
      expect(metric.heightUnit, 'cm');
      expect(metric.weightUnit, 'kg');
    });

    test('imperial values convert to and from metric', () {
      const UnitPreferences imperial = UnitPreferences(metric: false);
      expect(imperial.toCentimeters(70), closeTo(177.8, 0.01));
      expect(imperial.toKilograms(160), closeTo(72.5748, 0.001));
      expect(imperial.fromCentimeters(177.8), closeTo(70, 0.01));
      expect(imperial.fromKilograms(72.5748), closeTo(160, 0.01));
      expect(imperial.heightUnit, 'in');
      expect(imperial.weightUnit, 'lb');
    });

    test('defaults to metric and follows the stored choice', () async {
      expect((await UnitPreferences.load()).metric, isTrue);
      await UnitPreferences.setMetric(false);
      expect((await UnitPreferences.load()).metric, isFalse);
      expect(
        (await UnitPreferences.load()).toKilograms(100),
        closeTo(45.359237, 0.000001),
      );
    });

    test('the unit choice is stored per account', () async {
      AccountScope.set('acc_one');
      await UnitPreferences.setMetric(false);
      expect((await UnitPreferences.load()).metric, isFalse);

      AccountScope.set('acc_two');
      expect((await UnitPreferences.load()).metric, isTrue);
    });
  });

  group('ProfilePhotoStore file names', () {
    test('the file name carries the account id', () {
      expect(
        ProfilePhotoStore.fileNameFor('acc_123'),
        'healthylife_profile_acc_123',
      );
      // Anything that is not safe in a file name becomes an underscore.
      expect(
        ProfilePhotoStore.fileNameFor('user/with:odd*chars'),
        'healthylife_profile_user_with_odd_chars',
      );
      expect(
        ProfilePhotoStore.fileNameFor('acc_123'),
        isNot(ProfilePhotoStore.fileNameFor('acc_456')),
      );
    });

    test('the extension is kept when allowed and defaults to jpg', () {
      expect(ProfilePhotoStore.extensionOf('/a/b/photo.PNG'), 'png');
      expect(ProfilePhotoStore.extensionOf('/a/b/photo.jpeg'), 'jpeg');
      expect(ProfilePhotoStore.extensionOf('/a/b/photo'), 'jpg');
      expect(ProfilePhotoStore.extensionOf('/a/b/photo.'), 'jpg');
      expect(ProfilePhotoStore.extensionOf('/a/b/photo.gif'), 'jpg');
    });

    test('the stored path key is scoped to the signed-in account', () {
      expect(ProfilePhotoStore.storageKey, 'healthylife_profile_image_path');
      AccountScope.set('acc_9');
      expect(
        ProfilePhotoStore.storageKey,
        'healthylife_profile_image_path@acc_9',
      );
    });

    test('saving without an account is refused', () async {
      expect(
        () => ProfilePhotoStore.save('/tmp/whatever.jpg'),
        throwsStateError,
      );
    });
  });
}
