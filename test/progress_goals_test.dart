import 'package:flutter_test/flutter_test.dart';

import 'package:healthylife/models/sleep_record.dart';
import 'package:healthylife/models/water_entry.dart';
import 'package:healthylife/models/workout_session.dart';
import 'package:healthylife/screens/progress/progress_analytics.dart';
import 'package:healthylife/screens/progress/progress_goals.dart';

WorkoutSession _session(String id, DateTime startedAt) => WorkoutSession(
  id: id,
  splitId: 'split_1',
  splitTitleEn: 'Upper Lower',
  splitTitleAr: 'أعلى وأسفل',
  dayTitleEn: 'Upper',
  dayTitleAr: 'أعلى',
  startedAt: startedAt,
  finishedAt: startedAt.add(const Duration(minutes: 45)),
  status: WorkoutSessionStatus.completed,
  exercises: List<WorkoutSessionExercise>.generate(
    3,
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

void main() {
  group('goal readings', () {
    test('a counted goal moves from below to reached', () {
      // Nothing logged yet is not a missed goal.
      expect(
        countGoalReading(done: 0, target: 4).status,
        GoalStatus.notStarted,
      );
      expect(countGoalReading(done: 1, target: 4).status, GoalStatus.close);
      expect(countGoalReading(done: 3, target: 4).status, GoalStatus.onTrack);
      expect(countGoalReading(done: 4, target: 4).status, GoalStatus.reached);
      expect(countGoalReading(done: 4, target: 4).ratio, 1);
      expect(countGoalReading(done: 2, target: null).status, GoalStatus.notSet);
    });

    test('a calorie goal counts a day inside its band', () {
      expect(
        bandGoalReading(value: 2000, target: 2000).status,
        GoalStatus.reached,
      );
      expect(
        bandGoalReading(value: 1900, target: 2000).status,
        GoalStatus.reached,
      );
      expect(
        bandGoalReading(value: 1700, target: 2000).status,
        GoalStatus.close,
      );
      expect(
        bandGoalReading(value: 1200, target: 2000).status,
        GoalStatus.below,
      );
      expect(
        bandGoalReading(value: 2100, target: 2000).status,
        GoalStatus.reached,
        reason: 'over the goal by 5% is still inside the band',
      );
      expect(
        bandGoalReading(value: null, target: 2000).status,
        GoalStatus.notSet,
      );
    });

    test('water and sleep are reached or passed', () {
      expect(
        minimumGoalReading(value: 2500, target: 2500).status,
        GoalStatus.reached,
      );
      expect(
        minimumGoalReading(value: 2700, target: 2500).status,
        GoalStatus.reached,
      );
      expect(
        minimumGoalReading(value: 2300, target: 2500).status,
        GoalStatus.close,
      );
      expect(
        minimumGoalReading(value: 1000, target: 2500).status,
        GoalStatus.below,
      );
    });

    test('weight progress follows the direction of the target', () {
      final losing = weightGoalReading(
        startKg: 92,
        currentKg: 86.4,
        targetKg: 80,
      );
      expect(losing.ratio, closeTo(0.47, 0.02));
      expect(losing.status, GoalStatus.close);

      final reached = weightGoalReading(
        startKg: 92,
        currentKg: 79,
        targetKg: 80,
      );
      expect(reached.status, GoalStatus.reached);

      final movingAway = weightGoalReading(
        startKg: 80,
        currentKg: 90,
        targetKg: 80,
      );
      expect(movingAway.status, GoalStatus.below);
      expect(movingAway.ratio, 0);

      expect(
        weightGoalReading(startKg: null, currentKg: 86, targetKg: 80).status,
        GoalStatus.notSet,
      );
    });
  });

  group('weekly workouts', () {
    test('counts the current week only', () {
      final today = DateTime(2026, 12, 6); // Sunday
      final start = weekStart(today);
      expect(start.weekday, DateTime.monday);

      final count = workoutsInWeek(<DateTime>[
        DateTime(2026, 12, 1, 18), // Tuesday, this week
        DateTime(2026, 12, 3, 18), // Thursday, this week
        DateTime(2026, 11, 28, 18), // last week
      ], today);

      expect(count, 2);
    });
  });

  group('monthly report', () {
    final today = DateTime(2026, 12, 6);

    ProgressAnalytics analytics({
      required DateTime start,
      required DateTime end,
      List<WorkoutSession> sessions = const <WorkoutSession>[],
      List<WaterEntry> water = const <WaterEntry>[],
      int? waterGoalMl,
    }) => ProgressAnalytics.build(
      start: start,
      end: end,
      sessions: sessions,
      nutritionEntries: const [],
      waterEntries: water,
      sleepRecords: const <SleepRecord>[],
      waterGoalMl: waterGoalMl,
      waterGoalByDay: <DateTime, int?>{
        for (final entry in water)
          DateTime(
            entry.dateTime.year,
            entry.dateTime.month,
            entry.dateTime.day,
          ): waterGoalMl,
      },
      sleepGoalMinutes: 480,
    );

    test('compares this month with the month before', () {
      final current = analytics(
        start: DateTime(2026, 12),
        end: DateTime(2026, 12, 7),
        sessions: <WorkoutSession>[
          _session('a', DateTime(2026, 12, 1, 18)),
          _session('b', DateTime(2026, 12, 3, 18)),
        ],
      );
      final previous = analytics(
        start: DateTime(2026, 11),
        end: DateTime(2026, 12),
        sessions: <WorkoutSession>[_session('c', DateTime(2026, 11, 10, 18))],
      );

      final report = MonthlyReport.build(
        today: today,
        current: current,
        previous: previous,
        weightChangeCurrent: -0.8,
        weightChangePrevious: -0.3,
        weightTarget: 80,
        weightCurrent: 86.4,
      );

      expect(report.monthStart, DateTime(2026, 12));
      expect(report.previousMonthStart, DateTime(2026, 11));
      expect(report.hasData, isTrue);
      expect(report.hasComparison, isTrue);

      final workouts = report.metric(MonthlyMetricKind.workouts)!;
      expect(workouts.current, 2);
      expect(workouts.previous, 1);
      expect(workouts.change, 1);

      final weight = report.metric(MonthlyMetricKind.weightChange)!;
      expect(weight.current, -0.8);
      expect(weight.higherIsBetter, isFalse);

      // Every insight carries the number behind it.
      expect(report.insights, isNotEmpty);
      expect(
        report.insights.map((insight) => insight.kind),
        contains(InsightKind.workoutsUp),
      );
      final workoutsInsight = report.insights.firstWhere(
        (insight) => insight.kind == InsightKind.workoutsUp,
      );
      expect(workoutsInsight.value, 1);
      expect(
        report.insights.map((insight) => insight.kind),
        contains(InsightKind.weightTowardGoal),
      );
    });

    test('a month with no records has nothing to compare', () {
      final empty = analytics(
        start: DateTime(2026, 12),
        end: DateTime(2026, 12, 7),
      );
      final report = MonthlyReport.build(
        today: today,
        current: empty,
        previous: empty,
        weightChangeCurrent: null,
        weightChangePrevious: null,
        weightTarget: null,
      );

      expect(report.hasData, isFalse);
      expect(report.insights, isEmpty);
    });

    test('weight moving away from the target is not called progress', () {
      final empty = analytics(
        start: DateTime(2026, 12),
        end: DateTime(2026, 12, 7),
      );
      final report = MonthlyReport.build(
        today: today,
        current: empty,
        previous: empty,
        weightChangeCurrent: 0.9,
        weightChangePrevious: null,
        weightTarget: 80,
        weightCurrent: 86.4,
      );

      expect(
        report.insights.map((insight) => insight.kind),
        isNot(contains(InsightKind.weightTowardGoal)),
      );
    });
  });
}
