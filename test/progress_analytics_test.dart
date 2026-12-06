import 'package:flutter_test/flutter_test.dart';

import 'package:healthylife/models/nutrition_models.dart';
import 'package:healthylife/models/sleep_record.dart';
import 'package:healthylife/models/water_entry.dart';
import 'package:healthylife/models/workout_session.dart';
import 'package:healthylife/screens/progress/progress_analytics.dart';

WorkoutSession _session({
  required String id,
  required DateTime startedAt,
  WorkoutSessionStatus status = WorkoutSessionStatus.completed,
  int exercises = 3,
}) {
  return WorkoutSession(
    id: id,
    splitId: 'split_1',
    splitTitleEn: 'Upper Lower',
    splitTitleAr: 'أعلى وأسفل',
    dayTitleEn: 'Upper',
    dayTitleAr: 'أعلى',
    startedAt: startedAt,
    finishedAt: startedAt.add(const Duration(minutes: 45)),
    status: status,
    exercises: List<WorkoutSessionExercise>.generate(
      exercises,
      (index) => WorkoutSessionExercise(
        id: 'ex_$index',
        nameEn: 'Bench Press',
        nameAr: 'بنش برس',
        muscleEn: 'Chest',
        muscleAr: 'صدر',
        equipmentEn: 'Barbell',
        equipmentAr: 'بار',
        sets: 3,
        reps: '10',
        restSeconds: 60,
        isCompleted: true,
      ),
    ),
  );
}

NutritionLogEntry _meal({
  required String id,
  required DateTime date,
  double? calories,
  double? protein,
  double? carbs,
  double? fat,
}) {
  return NutritionLogEntry(
    id: id,
    foodNameSnapshot: 'Meal',
    mealId: 'lunch',
    date: date,
    loggedAt: date,
    servingLabelSnapshot: '1 plate',
    servingGrams: 300,
    quantity: 1,
    nutrientsSnapshot: NutritionValues(
      caloriesKcal: calories,
      proteinG: protein,
      carbsG: carbs,
      fatG: fat,
    ),
  );
}

WaterEntry _water({required String id, required DateTime dateTime, required int ml}) =>
    WaterEntry(id: id, amountMl: ml, dateTime: dateTime);

SleepRecord _night({
  required String id,
  required DateTime bedtime,
  required DateTime wakeUp,
}) => SleepRecord(
  id: id,
  startAt: bedtime,
  wakeUpAt: wakeUp,
  quality: SleepQuality.good,
  notes: '',
  createdAt: wakeUp,
  updatedAt: wakeUp,
);

void main() {
  final today = DateTime(2026, 12, 6);
  final tomorrow = DateTime(2026, 12, 7);

  ProgressAnalytics build({
    DateTime? start,
    DateTime? end,
    List<WorkoutSession> sessions = const <WorkoutSession>[],
    List<NutritionLogEntry> meals = const <NutritionLogEntry>[],
    List<WaterEntry> water = const <WaterEntry>[],
    List<SleepRecord> sleep = const <SleepRecord>[],
    Map<DateTime, double?> caloriesGoals = const <DateTime, double?>{},
    Map<DateTime, int?> waterGoals = const <DateTime, int?>{},
    int? waterGoalMl,
    int sleepGoalMinutes = 480,
    NutritionTargets? targets,
  }) {
    return ProgressAnalytics.build(
      start: start ?? DateTime(2026, 11, 7),
      end: end ?? tomorrow,
      sessions: sessions,
      nutritionEntries: meals,
      waterEntries: water,
      sleepRecords: sleep,
      caloriesGoalByDay: caloriesGoals,
      waterGoalMl: waterGoalMl,
      waterGoalByDay: waterGoals,
      sleepGoalMinutes: sleepGoalMinutes,
      nutritionTargets: targets,
    );
  }

  group('empty records', () {
    test('every section reports no data instead of zero', () {
      final analytics = build();

      expect(analytics.workouts.hasData, isFalse);
      expect(analytics.workouts.consistencyPercent, isNull);
      expect(analytics.nutrition.hasData, isFalse);
      expect(analytics.nutrition.avgCalories, isNull);
      expect(analytics.water.hasData, isFalse);
      expect(analytics.water.avgMl, isNull);
      expect(analytics.water.consistencyPercent, isNull);
      expect(analytics.sleep.hasData, isFalse);
      expect(analytics.sleep.avgMinutes, isNull);
      expect(analytics.sleep.spreadMinutes, isNull);
    });
  });

  group('workouts', () {
    test('counts completed, partial, active days and the previous window', () {
      final analytics = build(
        start: DateTime(2026, 11, 30),
        end: tomorrow,
        sessions: <WorkoutSession>[
          _session(id: 'a', startedAt: DateTime(2026, 12, 1, 18)),
          _session(id: 'b', startedAt: DateTime(2026, 12, 3, 18)),
          _session(
            id: 'c',
            startedAt: DateTime(2026, 12, 3, 19),
            status: WorkoutSessionStatus.partiallyCompleted,
            exercises: 4,
          ),
          // Previous week, same length.
          _session(id: 'd', startedAt: DateTime(2026, 11, 25, 18)),
        ],
      );

      final workouts = analytics.workouts;
      expect(workouts.completed, 2);
      expect(workouts.partiallyCompleted, 1);
      expect(workouts.finished, 3);
      expect(workouts.activeDays, 2, reason: 'two distinct training days');
      expect(workouts.completedExercises, 10);
      expect(workouts.days, 7);
      expect(workouts.consistencyPercent, 29);
      expect(workouts.previousCompleted, 1);
      expect(workouts.completedDelta, 1);
      expect(workouts.activeDaysDelta, 1);
      expect(workouts.buckets.length, 7);
      expect(workouts.recent.first.id, 'c', reason: 'newest first');
    });

    test('a window with no previous records has no comparison', () {
      final analytics = build(
        start: DateTime(2026, 11, 30),
        end: tomorrow,
        sessions: <WorkoutSession>[
          _session(id: 'a', startedAt: DateTime(2026, 12, 2, 18)),
        ],
      );

      expect(analytics.workouts.completedDelta, isNull);
      expect(analytics.workouts.hasComparison, isFalse);
    });
  });

  group('nutrition', () {
    test('averages over logged days and counts the goal band', () {
      // The same 2,000 kcal goal was in force on all three days.
      final days = <DateTime, double?>{
        DateTime(2026, 11, 10): 2000,
        DateTime(2026, 11, 11): 2000,
        DateTime(2026, 11, 12): 2000,
      };
      final analytics = build(
        meals: <NutritionLogEntry>[
          _meal(
            id: '1',
            date: DateTime(2026, 11, 10),
            calories: 2000,
            protein: 120,
            carbs: 200,
            fat: 60,
          ),
          _meal(
            id: '2',
            date: DateTime(2026, 11, 11),
            calories: 1000,
            protein: 60,
            carbs: 100,
            fat: 30,
          ),
          _meal(
            id: '3',
            date: DateTime(2026, 11, 12),
            calories: 1500,
            protein: 90,
            carbs: 150,
            fat: 45,
          ),
        ],
        caloriesGoals: days,
        targets: NutritionTargets(
          effectiveFrom: DateTime(2026, 1, 1),
          caloriesKcal: 2000,
          proteinG: 150,
        ),
      );

      final nutrition = analytics.nutrition;
      expect(nutrition.loggedDays, 3);
      expect(nutrition.avgCalories, 1500);
      expect(nutrition.avgProteinG, 90);
      expect(nutrition.hasGoal, isTrue);
      expect(nutrition.caloriesGoal, 2000);
      expect(nutrition.daysWithGoal, 3);
      // 2000 sits exactly on the goal, 1000 and 1500 are outside a 10% band.
      expect(nutrition.daysInsideTarget, 1);
      expect(nutrition.proteinTargetG, 150);
    });

    test('a meal with no calories is not counted as a zero-calorie day', () {
      final analytics = build(
        meals: <NutritionLogEntry>[
          _meal(
            id: '1',
            date: DateTime(2026, 11, 10),
            calories: 1800,
            protein: 100,
          ),
          _meal(id: '2', date: DateTime(2026, 11, 11), protein: 40),
        ],
      );

      expect(analytics.nutrition.loggedDays, 2);
      expect(analytics.nutrition.avgCalories, 1800);
    });
  });

  group('water', () {
    test('averages logged days and counts the days that reached the goal', () {
      final analytics = build(
        water: <WaterEntry>[
          _water(id: '1', dateTime: DateTime(2026, 11, 10, 12), ml: 2500),
          _water(id: '2', dateTime: DateTime(2026, 11, 11, 12), ml: 1000),
          _water(id: '3', dateTime: DateTime(2026, 11, 11, 18), ml: 500),
        ],
        waterGoalMl: 2000,
        waterGoals: <DateTime, int?>{
          DateTime(2026, 11, 10): 2000,
          DateTime(2026, 11, 11): 2000,
        },
      );

      final water = analytics.water;
      expect(water.loggedDays, 2);
      expect(water.avgMl, 2000);
      expect(water.daysAchieved, 1);
      expect(water.daysWithGoal, 2);
      expect(water.hasGoal, isTrue);
      expect(water.consistencyPercent, 3, reason: '1 day of 30');
    });

    test('a goal added later does not rewrite the earlier days', () {
      final analytics = build(
        water: <WaterEntry>[
          _water(id: '1', dateTime: DateTime(2026, 11, 10, 12), ml: 2500),
        ],
        waterGoalMl: 2000,
        waterGoals: <DateTime, int?>{DateTime(2026, 11, 10): null},
      );

      // The per-day read says no goal existed that day, so it is not counted as
      // a day that reached the goal.
      expect(analytics.water.daysAchieved, 0);
    });
  });

  group('sleep', () {
    test('averages bedtimes across midnight and measures the spread', () {
      final analytics = build(
        sleep: <SleepRecord>[
          _night(
            id: '1',
            bedtime: DateTime(2026, 11, 10, 23, 30),
            wakeUp: DateTime(2026, 11, 11, 7),
          ),
          _night(
            id: '2',
            bedtime: DateTime(2026, 11, 11, 0, 20),
            wakeUp: DateTime(2026, 11, 11, 7, 10),
          ),
        ],
      );

      final sleep = analytics.sleep;
      expect(sleep.nights, 2);
      expect(sleep.avgMinutes, 430);
      expect(sleep.avgBedtimeMinutes, 1435, reason: '23:55');
      expect(sleep.avgWakeMinutes, 425, reason: '07:05');
      expect(sleep.spreadMinutes, 20);
      expect(sleep.nightsAtGoal, 0, reason: 'both nights are under 8h');
    });
  });

  group('buckets', () {
    test('a month is split by day and a quarter by week', () {
      final month = build(
        start: DateTime(2026, 11, 7),
        end: tomorrow,
        water: <WaterEntry>[
          _water(id: '1', dateTime: DateTime(2026, 11, 10, 12), ml: 2000),
        ],
      );
      expect(month.unit, AnalyticsBucketUnit.day);
      expect(month.water.buckets.length, 30);
      expect(
        month.water.buckets.where((bucket) => bucket.hasData).length,
        1,
      );

      final quarter = build(start: DateTime(2026, 9, 8), end: tomorrow);
      expect(quarter.unit, AnalyticsBucketUnit.week);
      expect(quarter.water.buckets.length, 13);
    });

    test('a missing day is an empty bucket, not a zero bar', () {
      final analytics = build(
        start: DateTime(2026, 11, 30),
        end: tomorrow,
        water: <WaterEntry>[
          _water(id: '1', dateTime: DateTime(2026, 12, 1, 12), ml: 1500),
        ],
      );

      final filled = analytics.water.buckets
          .where((bucket) => bucket.hasData)
          .toList();
      expect(filled.length, 1);
      expect(filled.single.value, 1500);
    });
  });

  group('today', () {
    test('records outside the window are ignored', () {
      final analytics = build(
        start: DateTime(2026, 11, 30),
        end: tomorrow,
        meals: <NutritionLogEntry>[
          _meal(id: 'old', date: DateTime(2026, 1, 1), calories: 3000),
          _meal(id: 'new', date: today, calories: 1200),
        ],
      );

      expect(analytics.nutrition.loggedDays, 1);
      expect(analytics.nutrition.avgCalories, 1200);
    });
  });
}
