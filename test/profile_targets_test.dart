import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/local_nutrition_repository.dart';
import 'package:healthylife/services/local_water_repository.dart';
import 'package:healthylife/services/local_weight_repository.dart';
import 'package:healthylife/services/profile_data_store.dart';
import 'package:healthylife/services/profile_targets.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

ProfileData _profile({
  double? heightCm = 180,
  double? weightKg = 82,
  double? targetKg = 75,
  String dateOfBirth = '06/05/1996',
  String? gender = 'male',
  String? activityLevel = 'moderate',
  String? goal = 'lose',
}) => ProfileData(
  fullName: 'Sample',
  phoneNumber: '01000000000',
  emailAddress: 'sample@example.com',
  dateOfBirth: dateOfBirth,
  heightCm: heightCm,
  currentWeightKg: weightKg,
  targetWeightKg: targetKg,
  gender: gender,
  activityLevel: activityLevel,
  goal: goal,
);

final DateTime _today = DateTime(2026, 12, 8);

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

  test('BMR follows Mifflin-St Jeor for men', () {
    // 10 x 82 + 6.25 x 180 - 5 x 30 + 5
    expect(ProfileTargets.bmr(_profile(), today: _today), 1800);
  });

  test('BMR uses the female constant for women', () {
    expect(ProfileTargets.bmr(_profile(gender: 'female'), today: _today), 1634);
  });

  test(
    'maintenance calories are BMR times the activity level, rounded to 10',
    () {
      expect(
        ProfileTargets.dailyCalories(_profile(goal: 'maintain'), today: _today),
        2790,
      );
      expect(
        ProfileTargets.dailyCalories(
          _profile(goal: 'maintain', activityLevel: 'low'),
          today: _today,
        ),
        2480,
      );
      expect(
        ProfileTargets.dailyCalories(
          _profile(goal: 'maintain', activityLevel: 'high'),
          today: _today,
        ),
        3110,
      );
    },
  );

  test(
    'the onboarding goal takes 500 off for cutting and adds 300 for bulking',
    () {
      // 2790 maintenance.
      expect(
        ProfileTargets.dailyCalories(_profile(goal: 'lose'), today: _today),
        2290,
      );
      expect(
        ProfileTargets.dailyCalories(_profile(goal: 'gain'), today: _today),
        3090,
      );
      // A missing goal leaves the target at maintenance.
      expect(
        ProfileTargets.dailyCalories(_profile(goal: null), today: _today),
        2790,
      );
    },
  );

  test('macros split the calorie target 30/40/30 into whole grams', () {
    final MacroTargets? macros = ProfileTargets.macrosFor(2290);
    expect(macros?.proteinG, 172); // 2290 x 0.30 / 4
    expect(macros?.carbsG, 229); // 2290 x 0.40 / 4
    expect(macros?.fatG, 76); // 2290 x 0.30 / 9
    expect(ProfileTargets.macrosFor(null), isNull);
  });

  test('water goal is 35 ml per kilogram, rounded to 50 ml', () {
    expect(ProfileTargets.waterGoalMl(_profile()), 2850);
    expect(ProfileTargets.waterGoalMl(_profile(weightKg: 60)), 2100);
  });

  test('age is read from the onboarding date picker format', () {
    expect(ProfileTargets.ageFrom('06/05/1996', today: _today), 30);
    expect(ProfileTargets.ageFrom('2004-05-06', today: _today), 22);
    expect(ProfileTargets.ageFrom('07/05/1996', today: _today), 30);
  });

  test('a missing value leaves the goal unset instead of guessing', () {
    expect(ProfileTargets.bmr(_profile(gender: null), today: _today), isNull);
    expect(ProfileTargets.bmr(_profile(heightCm: null), today: _today), isNull);
    expect(ProfileTargets.bmr(_profile(weightKg: null), today: _today), isNull);
    expect(
      ProfileTargets.dailyCalories(
        _profile(activityLevel: null),
        today: _today,
      ),
      isNull,
    );
    expect(ProfileTargets.waterGoalMl(_profile(weightKg: null)), isNull);
    expect(ProfileTargets.ageFrom('', today: _today), isNull);
    expect(ProfileTargets.ageFrom('not a date', today: _today), isNull);
  });

  group('repositories fall back to the onboarding profile', () {
    test(
      'the water goal comes from body weight when none was ever set',
      () async {
        await ProfileDataStore.save(_profile());
        final LocalWaterRepository repository = LocalWaterRepository();
        expect(await repository.getDailyGoalMl(), 2850);
      },
    );

    test('a goal the user saved wins over the derived one', () async {
      await ProfileDataStore.save(_profile());
      final LocalWaterRepository repository = LocalWaterRepository();
      await repository.setDailyGoalMl(2000);
      expect(await repository.getDailyGoalMl(), 2000);
    });

    test(
      'the weight target comes from onboarding when none was set here',
      () async {
        await ProfileDataStore.save(_profile());
        final LocalWeightRepository repository = LocalWeightRepository();
        expect(await repository.getTargetWeightKg(), 75);
      },
    );

    test('a target the user set wins over the onboarding one', () async {
      await ProfileDataStore.save(_profile());
      final LocalWeightRepository repository = LocalWeightRepository();
      await repository.setTargetWeightKg(70);
      expect(await repository.getTargetWeightKg(), 70);
    });

    test('calories are derived when the goals screen has no target', () async {
      await ProfileDataStore.save(_profile());
      final LocalNutritionRepository repository = LocalNutritionRepository();
      final targets = await repository.getTargetsForDate(DateTime.now());
      // 2790 maintenance minus the 500 of a cutting goal.
      expect(targets.caloriesKcal, 2290);
      expect(targets.effectiveProteinG, 172);
      expect(targets.effectiveCarbsG, 229);
      expect(targets.effectiveFatG, 76);
    });

    test('an empty profile leaves every goal unset', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      PrefsCache.clear();
      final LocalWaterRepository water = LocalWaterRepository();
      final LocalWeightRepository weight = LocalWeightRepository();
      final LocalNutritionRepository nutrition = LocalNutritionRepository();
      expect(await water.getDailyGoalMl(), isNull);
      expect(await weight.getTargetWeightKg(), isNull);
      expect(
        (await nutrition.getTargetsForDate(DateTime.now())).caloriesKcal,
        isNull,
      );
    });
  });
}
