import 'dart:math' as math;

import '../../models/nutrition_models.dart';
import '../../models/sleep_record.dart';
import '../../models/water_entry.dart';
import '../../models/workout_session.dart';

/// Every number the Analytics page shows, computed from the records the
/// Nutrition, Workouts, Water and Sleep modules already saved.
///
/// Nothing here estimates or fills a gap: a metric with no records comes back
/// as null and the page shows an empty state or a dash instead of a zero.
/// This file has no Flutter imports so the maths can be tested on its own.

DateTime analyticsDateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

bool analyticsInWindow(DateTime value, DateTime start, DateTime end) =>
    !value.isBefore(start) && value.isBefore(end);

enum AnalyticsBucketUnit { day, week }

/// One bar of a chart: a day, or a week when the window is long.
class AnalyticsBucket {
  const AnalyticsBucket({
    required this.start,
    required this.end,
    required this.value,
    required this.hasData,
  });

  /// Inclusive first day of the bucket.
  final DateTime start;

  /// Exclusive day after the bucket.
  final DateTime end;

  /// The bucket's total, or its average for a metric measured per night.
  final double value;

  /// False when nothing was recorded in this bucket. The chart draws an empty
  /// track instead of a zero-height bar so a missing day is not read as a real
  /// zero.
  final bool hasData;
}

/// A window is split into day buckets up to [maxDayBuckets] days, and into
/// week buckets beyond that, so a 90-day window does not draw 90 hairlines.
AnalyticsBucketUnit analyticsBucketUnit(DateTime start, DateTime end) =>
    end.difference(start).inDays <= 31
    ? AnalyticsBucketUnit.day
    : AnalyticsBucketUnit.week;

List<AnalyticsBucket> buildAnalyticsBuckets({
  required DateTime start,
  required DateTime end,
  required double? Function(DateTime bucketStart, DateTime bucketEnd) valueOf,
  int maxDayBuckets = 31,
}) {
  final days = end.difference(start).inDays;
  if (days <= 0) return const <AnalyticsBucket>[];
  final unitDays = days <= maxDayBuckets ? 1 : 7;
  final buckets = <AnalyticsBucket>[];
  for (int offset = 0; offset < days; offset += unitDays) {
    final bucketStart = DateTime(start.year, start.month, start.day + offset);
    var bucketEnd = DateTime(
      start.year,
      start.month,
      start.day + offset + unitDays,
    );
    if (bucketEnd.isAfter(end)) bucketEnd = end;
    final value = valueOf(bucketStart, bucketEnd);
    buckets.add(
      AnalyticsBucket(
        start: bucketStart,
        end: bucketEnd,
        value: value ?? 0,
        hasData: value != null,
      ),
    );
  }
  return buckets;
}

/// The share of a calorie goal a day may miss by and still count as on target.
const double analyticsCaloriesBand = 0.10;

class WorkoutAnalytics {
  const WorkoutAnalytics({
    required this.completed,
    required this.partiallyCompleted,
    required this.inProgress,
    required this.completedExercises,
    required this.activeDays,
    required this.days,
    required this.previousCompleted,
    required this.previousActiveDays,
    required this.previousHasData,
    required this.buckets,
    required this.unit,
    required this.recent,
  });

  final int completed;
  final int partiallyCompleted;
  final int inProgress;
  final int completedExercises;

  /// Days with at least one session started.
  final int activeDays;

  /// Days in the selected window.
  final int days;

  final int previousCompleted;
  final int previousActiveDays;
  final bool previousHasData;

  final List<AnalyticsBucket> buckets;
  final AnalyticsBucketUnit unit;

  /// Newest first, at most five.
  final List<WorkoutSession> recent;

  bool get hasData => completed + partiallyCompleted + inProgress > 0;

  int get finished => completed + partiallyCompleted;

  bool get hasComparison => previousHasData;

  int? get completedDelta => previousHasData ? completed - previousCompleted : null;

  int? get activeDaysDelta =>
      previousHasData ? activeDays - previousActiveDays : null;

  /// Active days over the days in the window. Null until there is a session.
  int? get consistencyPercent =>
      hasData && days > 0 ? ((activeDays / days) * 100).round() : null;

  double get consistencyRatio =>
      days <= 0 ? 0 : (activeDays / days).clamp(0.0, 1.0).toDouble();
}

class NutritionAnalytics {
  const NutritionAnalytics({
    required this.loggedDays,
    required this.avgCalories,
    required this.previousAvgCalories,
    required this.caloriesGoal,
    required this.daysInsideTarget,
    required this.daysWithGoal,
    required this.avgProteinG,
    required this.avgCarbsG,
    required this.avgFatG,
    required this.proteinTargetG,
    required this.carbsTargetG,
    required this.fatTargetG,
    required this.buckets,
    required this.unit,
  });

  /// Days with at least one food entry.
  final int loggedDays;

  /// Averaged over the logged days only, never over the empty ones.
  final double? avgCalories;
  final double? previousAvgCalories;

  final double? caloriesGoal;

  /// Logged days whose calories landed within [analyticsCaloriesBand] of the
  /// goal that was in force on that day.
  final int daysInsideTarget;

  /// Logged days that had a calorie goal at all.
  final int daysWithGoal;

  final double? avgProteinG;
  final double? avgCarbsG;
  final double? avgFatG;

  final double? proteinTargetG;
  final double? carbsTargetG;
  final double? fatTargetG;

  final List<AnalyticsBucket> buckets;
  final AnalyticsBucketUnit unit;

  bool get hasData => loggedDays > 0;

  bool get hasCalories => avgCalories != null;

  bool get hasGoal => caloriesGoal != null && caloriesGoal! > 0;

  bool get hasComparison => previousAvgCalories != null;

  double? get caloriesDelta =>
      (avgCalories != null && previousAvgCalories != null)
      ? avgCalories! - previousAvgCalories!
      : null;

  bool get hasMacros =>
      avgProteinG != null || avgCarbsG != null || avgFatG != null;
}

class WaterAnalytics {
  const WaterAnalytics({
    required this.loggedDays,
    required this.avgMl,
    required this.previousAvgMl,
    required this.goalMl,
    required this.daysAchieved,
    required this.daysWithGoal,
    required this.previousDaysAchieved,
    required this.previousHasData,
    required this.days,
    required this.buckets,
    required this.unit,
  });

  final int loggedDays;
  final double? avgMl;
  final double? previousAvgMl;
  final int? goalMl;

  /// Days whose total reached the goal in force on that day.
  final int daysAchieved;
  final int daysWithGoal;

  final int previousDaysAchieved;
  final bool previousHasData;
  final int days;

  final List<AnalyticsBucket> buckets;
  final AnalyticsBucketUnit unit;

  bool get hasData => loggedDays > 0;

  bool get hasGoal => goalMl != null && goalMl! > 0;

  bool get hasComparison => previousAvgMl != null;

  double? get avgDelta =>
      (avgMl != null && previousAvgMl != null) ? avgMl! - previousAvgMl! : null;

  int? get achievedDelta =>
      previousHasData ? daysAchieved - previousDaysAchieved : null;

  int? get consistencyPercent => hasGoal && days > 0
      ? ((daysAchieved / days) * 100).round()
      : null;
}

class SleepAnalytics {
  const SleepAnalytics({
    required this.nights,
    required this.avgMinutes,
    required this.previousAvgMinutes,
    required this.goalMinutes,
    required this.nightsAtGoal,
    required this.avgBedtimeMinutes,
    required this.avgWakeMinutes,
    required this.spreadMinutes,
    required this.previousHasData,
    required this.buckets,
    required this.unit,
  });

  final int nights;
  final int? avgMinutes;
  final int? previousAvgMinutes;
  final int goalMinutes;
  final int nightsAtGoal;

  /// Clock minute of the day: 23:30 reads as 1410.
  final int? avgBedtimeMinutes;
  final int? avgWakeMinutes;

  /// Standard deviation of the night lengths, so consistency is a measured
  /// number and not a guess.
  final int? spreadMinutes;

  final bool previousHasData;

  final List<AnalyticsBucket> buckets;
  final AnalyticsBucketUnit unit;

  bool get hasData => nights > 0;

  bool get hasComparison => previousAvgMinutes != null;

  int? get avgDelta => (avgMinutes != null && previousAvgMinutes != null)
      ? avgMinutes! - previousAvgMinutes!
      : null;

  int? get nightsAtGoalPercent =>
      nights > 0 ? ((nightsAtGoal / nights) * 100).round() : null;
}

class ProgressAnalytics {
  const ProgressAnalytics({
    required this.start,
    required this.end,
    required this.unit,
    required this.workouts,
    required this.nutrition,
    required this.water,
    required this.sleep,
  });

  /// Inclusive first day of the window.
  final DateTime start;

  /// Exclusive day after the window.
  final DateTime end;

  final AnalyticsBucketUnit unit;

  final WorkoutAnalytics workouts;
  final NutritionAnalytics nutrition;
  final WaterAnalytics water;
  final SleepAnalytics sleep;

  int get days => end.difference(start).inDays;

  /// Builds both the selected window and the window right before it, which is
  /// what every comparison on the page is measured against.
  ///
  /// [caloriesGoalByDay] holds the calorie goal that was in force on a given
  /// day, so a goal changed mid-period is judged against the right number.
  static ProgressAnalytics build({
    required DateTime start,
    required DateTime end,
    required List<WorkoutSession> sessions,
    required List<NutritionLogEntry> nutritionEntries,
    required List<WaterEntry> waterEntries,
    required List<SleepRecord> sleepRecords,
    Map<DateTime, double?> caloriesGoalByDay = const <DateTime, double?>{},
    int? waterGoalMl,
    required int sleepGoalMinutes,
    NutritionTargets? nutritionTargets,
    Map<DateTime, int?> waterGoalByDay = const <DateTime, int?>{},
  }) {
    final days = end.difference(start).inDays;
    final previousStart = start.subtract(Duration(days: days));
    final previousEnd = start;

    return ProgressAnalytics(
      start: start,
      end: end,
      unit: analyticsBucketUnit(start, end),
      workouts: _workouts(start, end, previousStart, previousEnd, sessions),
      nutrition: _nutrition(
        start,
        end,
        previousStart,
        previousEnd,
        nutritionEntries,
        caloriesGoalByDay,
        nutritionTargets,
      ),
      water: _water(
        start,
        end,
        previousStart,
        previousEnd,
        waterEntries,
        waterGoalMl,
        waterGoalByDay,
      ),
      sleep: _sleep(
        start,
        end,
        previousStart,
        previousEnd,
        sleepRecords,
        sleepGoalMinutes,
      ),
    );
  }

  static WorkoutAnalytics _workouts(
    DateTime start,
    DateTime end,
    DateTime previousStart,
    DateTime previousEnd,
    List<WorkoutSession> sessions,
  ) {
    final current = sessions
        .where((session) => analyticsInWindow(session.startedAt, start, end))
        .toList();
    final previous = sessions
        .where(
          (session) =>
              analyticsInWindow(session.startedAt, previousStart, previousEnd),
        )
        .toList();

    int countOf(List<WorkoutSession> items, WorkoutSessionStatus status) =>
        items.where((session) => session.status == status).length;

    Set<DateTime> activeDaysOf(List<WorkoutSession> items) =>
        items.map((session) => analyticsDateOnly(session.startedAt)).toSet();

    final buckets = buildAnalyticsBuckets(
      start: start,
      end: end,
      valueOf: (bucketStart, bucketEnd) {
        final inBucket = current.where(
          (session) => analyticsInWindow(
            session.startedAt,
            bucketStart,
            bucketEnd,
          ),
        );
        if (inBucket.isEmpty) return null;
        return inBucket.length.toDouble();
      },
    );

    final recent = List<WorkoutSession>.of(current)
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));

    return WorkoutAnalytics(
      completed: countOf(current, WorkoutSessionStatus.completed),
      partiallyCompleted: countOf(
        current,
        WorkoutSessionStatus.partiallyCompleted,
      ),
      inProgress: countOf(current, WorkoutSessionStatus.inProgress),
      completedExercises: current.fold<int>(
        0,
        (sum, session) => sum + session.completedExercises,
      ),
      activeDays: activeDaysOf(current).length,
      days: end.difference(start).inDays,
      previousCompleted: countOf(previous, WorkoutSessionStatus.completed),
      previousActiveDays: activeDaysOf(previous).length,
      previousHasData: previous.isNotEmpty,
      buckets: buckets,
      unit: analyticsBucketUnit(start, end),
      recent: recent.take(5).toList(),
    );
  }

  static NutritionAnalytics _nutrition(
    DateTime start,
    DateTime end,
    DateTime previousStart,
    DateTime previousEnd,
    List<NutritionLogEntry> entries,
    Map<DateTime, double?> caloriesGoalByDay,
    NutritionTargets? targets,
  ) {
    final current = entries
        .where((entry) => analyticsInWindow(entry.date, start, end))
        .toList();
    final previous = entries
        .where(
          (entry) =>
              analyticsInWindow(entry.date, previousStart, previousEnd),
        )
        .toList();

    Map<DateTime, double> totalsOf(
      List<NutritionLogEntry> items,
      double? Function(NutritionValues values) pick,
    ) {
      final totals = <DateTime, double>{};
      for (final entry in items) {
        final value = pick(entry.nutrientsSnapshot);
        if (value == null) continue;
        final day = analyticsDateOnly(entry.date);
        totals[day] = (totals[day] ?? 0) + value;
      }
      return totals;
    }

    final caloriesByDay = totalsOf(
      current,
      (values) => values.caloriesKcal,
    );
    final previousCaloriesByDay = totalsOf(
      previous,
      (values) => values.caloriesKcal,
    );
    final proteinByDay = totalsOf(current, (values) => values.proteinG);
    final carbsByDay = totalsOf(current, (values) => values.carbsG);
    final fatByDay = totalsOf(current, (values) => values.fatG);

    double? averageOf(Map<DateTime, double> totals) {
      final values = totals.values.where((value) => value > 0).toList();
      if (values.isEmpty) return null;
      return values.fold<double>(0, (sum, value) => sum + value) /
          values.length;
    }

    int daysInsideTarget = 0;
    int daysWithGoal = 0;
    for (final entry in caloriesByDay.entries) {
      final goal = caloriesGoalByDay[entry.key];
      if (goal == null || goal <= 0) continue;
      daysWithGoal += 1;
      final difference = (entry.value - goal).abs();
      if (difference <= goal * analyticsCaloriesBand) daysInsideTarget += 1;
    }

    final buckets = buildAnalyticsBuckets(
      start: start,
      end: end,
      valueOf: (bucketStart, bucketEnd) {
        final inBucket = current.where(
          (entry) => analyticsInWindow(entry.date, bucketStart, bucketEnd),
        );
        final withCalories = inBucket
            .map((entry) => entry.nutrientsSnapshot.caloriesKcal)
            .whereType<double>()
            .toList();
        if (withCalories.isEmpty) return null;
        return withCalories.fold<double>(0, (sum, value) => sum + value);
      },
    );

    final loggedDays = current
        .map((entry) => analyticsDateOnly(entry.date))
        .toSet()
        .length;

    return NutritionAnalytics(
      loggedDays: loggedDays,
      avgCalories: averageOf(caloriesByDay),
      previousAvgCalories: averageOf(previousCaloriesByDay),
      caloriesGoal: targets?.caloriesKcal,
      daysInsideTarget: daysInsideTarget,
      daysWithGoal: daysWithGoal,
      avgProteinG: averageOf(proteinByDay),
      avgCarbsG: averageOf(carbsByDay),
      avgFatG: averageOf(fatByDay),
      proteinTargetG: targets?.effectiveProteinG,
      carbsTargetG: targets?.effectiveCarbsG,
      fatTargetG: targets?.effectiveFatG,
      buckets: buckets,
      unit: analyticsBucketUnit(start, end),
    );
  }

  static WaterAnalytics _water(
    DateTime start,
    DateTime end,
    DateTime previousStart,
    DateTime previousEnd,
    List<WaterEntry> entries,
    int? goalMl,
    Map<DateTime, int?> goalByDay,
  ) {
    final current = entries
        .where((entry) => analyticsInWindow(entry.dateTime, start, end))
        .toList();
    final previous = entries
        .where(
          (entry) =>
              analyticsInWindow(entry.dateTime, previousStart, previousEnd),
        )
        .toList();

    Map<DateTime, int> totalsOf(List<WaterEntry> items) {
      final totals = <DateTime, int>{};
      for (final entry in items) {
        final day = analyticsDateOnly(entry.dateTime);
        totals[day] = (totals[day] ?? 0) + entry.amountMl;
      }
      return totals;
    }

    final totals = totalsOf(current);
    final previousTotals = totalsOf(previous);

    double? averageOf(Map<DateTime, int> values) {
      if (values.isEmpty) return null;
      final sum = values.values.fold<int>(0, (total, value) => total + value);
      return sum / values.length;
    }

    int daysAchieved = 0;
    int daysWithGoal = 0;
    for (final entry in totals.entries) {
      // A day with an entry in the goal history uses that day's goal, even when
      // it is null: a goal added today must not rewrite last week.
      final dayGoal = goalByDay.containsKey(entry.key)
          ? goalByDay[entry.key]
          : goalMl;
      if (dayGoal == null || dayGoal <= 0) continue;
      daysWithGoal += 1;
      if (entry.value >= dayGoal) daysAchieved += 1;
    }

    int previousDaysAchieved = 0;
    for (final entry in previousTotals.entries) {
      if (goalMl == null || goalMl <= 0) continue;
      if (entry.value >= goalMl) previousDaysAchieved += 1;
    }

    final buckets = buildAnalyticsBuckets(
      start: start,
      end: end,
      valueOf: (bucketStart, bucketEnd) {
        final inBucket = current.where(
          (entry) => analyticsInWindow(entry.dateTime, bucketStart, bucketEnd),
        );
        if (inBucket.isEmpty) return null;
        return inBucket
            .fold<int>(0, (sum, entry) => sum + entry.amountMl)
            .toDouble();
      },
    );

    return WaterAnalytics(
      loggedDays: totals.length,
      avgMl: averageOf(totals),
      previousAvgMl: averageOf(previousTotals),
      goalMl: goalMl,
      daysAchieved: daysAchieved,
      daysWithGoal: daysWithGoal,
      previousDaysAchieved: previousDaysAchieved,
      previousHasData: previous.isNotEmpty,
      days: end.difference(start).inDays,
      buckets: buckets,
      unit: analyticsBucketUnit(start, end),
    );
  }

  static SleepAnalytics _sleep(
    DateTime start,
    DateTime end,
    DateTime previousStart,
    DateTime previousEnd,
    List<SleepRecord> records,
    int goalMinutes,
  ) {
    final current = records
        .where((record) => analyticsInWindow(record.wakeUpAt, start, end))
        .toList();
    final previous = records
        .where(
          (record) =>
              analyticsInWindow(record.wakeUpAt, previousStart, previousEnd),
        )
        .toList();

    int? averageDuration(List<SleepRecord> items) {
      if (items.isEmpty) return null;
      final total = items.fold<int>(
        0,
        (sum, record) => sum + record.durationMinutes,
      );
      return (total / items.length).round();
    }

    /// Bedtimes are averaged on a clock that runs past midnight, so 23:30 and
    /// 00:20 average to midnight instead of to noon.
    int? averageBedtime(List<SleepRecord> items) {
      if (items.isEmpty) return null;
      final shifted = items.map((record) {
        final minutes = record.startAt.hour * 60 + record.startAt.minute;
        return minutes < 12 * 60 ? minutes + 24 * 60 : minutes;
      }).toList();
      final total = shifted.fold<int>(0, (sum, value) => sum + value);
      return (total / shifted.length).round() % (24 * 60);
    }

    int? averageWake(List<SleepRecord> items) {
      if (items.isEmpty) return null;
      final total = items.fold<int>(
        0,
        (sum, record) => sum + record.wakeUpAt.hour * 60 + record.wakeUpAt.minute,
      );
      return (total / items.length).round();
    }

    int? spread(List<SleepRecord> items) {
      if (items.length < 2) return null;
      final values = items
          .map((record) => record.durationMinutes.toDouble())
          .toList();
      final mean = values.fold<double>(0, (sum, value) => sum + value) /
          values.length;
      final variance =
          values.fold<double>(
            0,
            (sum, value) => sum + math.pow(value - mean, 2).toDouble(),
          ) /
          values.length;
      return math.sqrt(variance).round();
    }

    final buckets = buildAnalyticsBuckets(
      start: start,
      end: end,
      valueOf: (bucketStart, bucketEnd) {
        final inBucket = current.where(
          (record) =>
              analyticsInWindow(record.wakeUpAt, bucketStart, bucketEnd),
        ).toList();
        if (inBucket.isEmpty) return null;
        final total = inBucket.fold<int>(
          0,
          (sum, record) => sum + record.durationMinutes,
        );
        return total / inBucket.length;
      },
    );

    return SleepAnalytics(
      nights: current.length,
      avgMinutes: averageDuration(current),
      previousAvgMinutes: averageDuration(previous),
      goalMinutes: goalMinutes,
      nightsAtGoal: current
          .where((record) => record.durationMinutes >= goalMinutes)
          .length,
      avgBedtimeMinutes: averageBedtime(current),
      avgWakeMinutes: averageWake(current),
      spreadMinutes: spread(current),
      previousHasData: previous.isNotEmpty,
      buckets: buckets,
      unit: analyticsBucketUnit(start, end),
    );
  }
}
