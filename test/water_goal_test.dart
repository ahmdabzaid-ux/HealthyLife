import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/water_entry.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/local_water_repository.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/retention.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/services/storage/secure_store.dart';

String _goalsKey() => AccountScope.key('healthylife.water.goals.v1');
String _legacyGoalKey() => AccountScope.key('healthylife.water.goalMl.v1');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    AccountScope.set(null);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
  });

  tearDown(() => AccountScope.set(null));

  group('water goal history', () {
    test('a new goal does not rewrite the goal shown for last week', () async {
      final LocalWaterRepository repository = LocalWaterRepository();
      final DateTime today = DateTime.now();
      final DateTime tenDaysAgo = DateTime(
        today.year,
        today.month,
        today.day - 10,
      );
      final DateTime twentyDaysAgo = DateTime(
        today.year,
        today.month,
        today.day - 20,
      );

      await repository.setDailyGoalMl(2000, effectiveFrom: tenDaysAgo);
      await repository.setDailyGoalMl(2500, effectiveFrom: today);

      expect(await repository.getDailyGoalMlFor(tenDaysAgo), 2000);
      expect(await repository.getDailyGoalMlFor(today), 2500);
      expect(await repository.getDailyGoalMl(), 2500);
      // No goal had started yet.
      expect(await repository.getDailyGoalMlFor(twentyDaysAgo), isNull);
    });

    test('two goals saved on the same day replace each other', () async {
      final LocalWaterRepository repository = LocalWaterRepository();
      final DateTime today = DateTime.now();

      await repository.setDailyGoalMl(1800, effectiveFrom: today);
      await repository.setDailyGoalMl(3000, effectiveFrom: today);

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(_goalsKey()), isNotNull);
      expect(await repository.getDailyGoalMlFor(today), 3000);
    });

    test('a goal written by an older build applies to every day', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        _legacyGoalKey(): 1700,
      });
      PrefsCache.clear();
      final LocalWaterRepository repository = LocalWaterRepository();

      expect(await repository.getDailyGoalMlFor(DateTime(2021, 5, 4)), 1700);
      expect(await repository.getDailyGoalMlFor(DateTime.now()), 1700);

      await repository.setDailyGoalMl(2400, effectiveFrom: DateTime.now());
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt(_legacyGoalKey()), isNull);
      // The old goal moves into the history instead of being lost: past days
      // keep the goal that was in force then.
      expect(await repository.getDailyGoalMlFor(DateTime(2021, 5, 4)), 1700);
      expect(await repository.getDailyGoalMl(), 2400);
    });

    test('clearing the goal clears both the history and the old key', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        _legacyGoalKey(): 1700,
      });
      PrefsCache.clear();
      final LocalWaterRepository repository = LocalWaterRepository();

      await repository.setDailyGoalMl(null);

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(_goalsKey()), isNull);
      expect(prefs.getInt(_legacyGoalKey()), isNull);
      expect(await repository.getDailyGoalMl(), isNull);
    });

    test('a zero or negative goal is treated as cleared', () async {
      final LocalWaterRepository repository = LocalWaterRepository();
      await repository.setDailyGoalMl(2200);
      await repository.setDailyGoalMl(0);
      expect(await repository.getDailyGoalMl(), isNull);
    });

    test('goals are stored per account', () async {
      AccountScope.set('acc_one');
      final LocalWaterRepository first = LocalWaterRepository();
      await first.setDailyGoalMl(2100);

      AccountScope.set('acc_two');
      final LocalWaterRepository second = LocalWaterRepository();
      expect(await second.getDailyGoalMl(), isNull);

      await second.setDailyGoalMl(2700);
      expect(await second.getDailyGoalMl(), 2700);

      AccountScope.set('acc_one');
      expect(await first.getDailyGoalMl(), 2100);
    });
  });

  group('water entry retention', () {
    test(
      'entries older than the retention window are dropped on write',
      () async {
        final LocalWaterRepository repository = LocalWaterRepository();
        final DateTime now = DateTime.now();
        final DateTime tooOld = now.subtract(
          Retention.dailyLogs + const Duration(days: 5),
        );

        await repository.addEntry(amountMl: 300, dateTime: tooOld);
        await repository.addEntry(amountMl: 250, dateTime: now);

        final List<WaterEntry> entries = await repository.getEntries();
        expect(entries.length, 1);
        expect(entries.single.amountMl, 250);
      },
    );
  });

  group('WaterGoal.effectiveFor', () {
    test('picks the newest goal that has started', () {
      final List<WaterGoal> goals = <WaterGoal>[
        WaterGoal(effectiveFrom: DateTime(2024, 1, 1), goalMl: 1500),
        WaterGoal(effectiveFrom: DateTime(2024, 6, 1), goalMl: 2000),
        WaterGoal(effectiveFrom: DateTime(2024, 9, 1), goalMl: 2500),
      ];

      expect(WaterGoal.effectiveFor(goals, DateTime(2023, 12, 31)), isNull);
      expect(WaterGoal.effectiveFor(goals, DateTime(2024, 1, 1)), 1500);
      expect(WaterGoal.effectiveFor(goals, DateTime(2024, 5, 31)), 1500);
      expect(WaterGoal.effectiveFor(goals, DateTime(2024, 7, 20)), 2000);
      expect(WaterGoal.effectiveFor(goals, DateTime(2025, 3, 1)), 2500);
    });
  });
}
