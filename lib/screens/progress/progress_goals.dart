import 'dart:math' as math;

import '../../models/weight_goal.dart';
import 'progress_analytics.dart';

/// Goals and the monthly report, worked out from the records the modules
/// already save. No Flutter imports, so the numbers can be tested on their own.

/// How a goal is doing right now.
enum GoalStatus {
  /// The target is met.
  reached,

  /// Moving toward the target at a healthy pace.
  onTrack,

  /// Within reach, but not there yet.
  close,

  /// Behind the target.
  below,

  /// The app has no number to measure against.
  notSet,

  /// A target exists but nothing has been logged toward it yet, so there is
  /// no verdict to give. A brand new account is not behind on a goal it has
  /// not started.
  notStarted,
}

class GoalReading {
  const GoalReading({
    required this.status,
    required this.ratio,
    this.value,
    this.target,
  });

  final GoalStatus status;

  /// 0 at the start, 1 at the target.
  final double ratio;

  final double? value;
  final double? target;

  bool get hasGoal => status != GoalStatus.notSet;
}

/// The share of a daily calorie goal a day may miss by and still count as
/// inside the goal. The Analytics page uses the same band.
const double goalCaloriesBand = analyticsCaloriesBand;

GoalReading weightGoalReading({
  required double? startKg,
  required double? currentKg,
  required double? targetKg,
}) {
  if (startKg == null || currentKg == null || targetKg == null) {
    return const GoalReading(status: GoalStatus.notSet, ratio: 0);
  }
  final progress = WeightGoalProgress(
    startKg: startKg,
    currentKg: currentKg,
    targetKg: targetKg,
  );
  final ratio = progress.ratio.clamp(0.0, 1.0).toDouble();
  final status = progress.reachedTarget
      ? GoalStatus.reached
      : ratio >= 0.66
      ? GoalStatus.onTrack
      : ratio >= 0.33
      ? GoalStatus.close
      : GoalStatus.below;
  return GoalReading(
    status: status,
    ratio: ratio,
    value: currentKg,
    target: targetKg,
  );
}

/// A goal you count toward: a number done out of a number wanted.
GoalReading countGoalReading({required int done, required int? target}) {
  if (target == null || target <= 0) {
    return GoalReading(status: GoalStatus.notSet, ratio: 0, value: done.toDouble());
  }
  final ratio = (done / target).clamp(0.0, 1.0).toDouble();
  final status = done <= 0
      ? GoalStatus.notStarted
      : done >= target
      ? GoalStatus.reached
      : ratio >= 0.66
      ? GoalStatus.onTrack
      : GoalStatus.close;
  return GoalReading(
    status: status,
    ratio: ratio,
    value: done.toDouble(),
    target: target.toDouble(),
  );
}

/// A goal you want to land inside, such as calories for the day.
GoalReading bandGoalReading({
  required double? value,
  required double? target,
  double band = goalCaloriesBand,
}) {
  if (value == null || target == null || target <= 0) {
    return const GoalReading(status: GoalStatus.notSet, ratio: 0);
  }
  final difference = (value - target).abs();
  final ratio = (value / target).clamp(0.0, 1.0).toDouble();
  final status = difference <= target * band
      ? GoalStatus.reached
      : difference <= target * band * 2
      ? GoalStatus.close
      : GoalStatus.below;
  return GoalReading(
    status: status,
    ratio: ratio,
    value: value,
    target: target,
  );
}

/// A goal you want to reach or pass, such as water or sleep.
GoalReading minimumGoalReading({
  required double? value,
  required double? target,
  double closeAt = 0.9,
}) {
  if (value == null || target == null || target <= 0) {
    return const GoalReading(status: GoalStatus.notSet, ratio: 0);
  }
  final ratio = (value / target).clamp(0.0, 1.0).toDouble();
  final status = value >= target
      ? GoalStatus.reached
      : ratio >= closeAt
      ? GoalStatus.close
      : GoalStatus.below;
  return GoalReading(
    status: status,
    ratio: ratio,
    value: value,
    target: target,
  );
}

enum MonthlyMetricKind {
  weightChange,
  workouts,
  nutritionDays,
  waterDaysAtGoal,
  sleepAverage,
}

class MonthlyMetric {
  const MonthlyMetric({
    required this.kind,
    required this.current,
    required this.previous,
    required this.higherIsBetter,
  });

  final MonthlyMetricKind kind;
  final double? current;
  final double? previous;
  final bool higherIsBetter;

  double? get change =>
      (current != null && previous != null) ? current! - previous! : null;

  bool get hasComparison => current != null && previous != null;
}

enum InsightKind {
  workoutsUp,
  workoutsDown,
  nutritionUp,
  nutritionDown,
  waterUp,
  waterDown,
  sleepUp,
  sleepDown,
  weightTowardGoal,
}

/// One sentence on the page, always carrying the number that supports it.
class InsightFact {
  const InsightFact(this.kind, this.value);

  final InsightKind kind;
  final num value;
}

class MonthlyReport {
  const MonthlyReport({
    required this.monthStart,
    required this.monthEnd,
    required this.previousMonthStart,
    required this.metrics,
    required this.insights,
  });

  /// Inclusive first day of the reported month.
  final DateTime monthStart;

  /// Exclusive day after the reported month's window.
  final DateTime monthEnd;

  final DateTime previousMonthStart;

  final List<MonthlyMetric> metrics;
  final List<InsightFact> insights;

  bool get hasData => metrics.any((metric) => metric.current != null);

  bool get hasComparison => metrics.any((metric) => metric.hasComparison);

  MonthlyMetric? metric(MonthlyMetricKind kind) {
    for (final item in metrics) {
      if (item.kind == kind) return item;
    }
    return null;
  }

  /// Builds the report from two already-computed windows plus the weight
  /// movement in each, because weight is measured, not counted.
  static MonthlyReport build({
    required DateTime today,
    required ProgressAnalytics current,
    required ProgressAnalytics previous,
    required double? weightChangeCurrent,
    required double? weightChangePrevious,
    required double? weightTarget,
    double? weightCurrent,
  }) {
    final monthStart = DateTime(today.year, today.month);
    final previousMonthStart = DateTime(today.year, today.month - 1);

    final metrics = <MonthlyMetric>[
      MonthlyMetric(
        kind: MonthlyMetricKind.weightChange,
        current: weightChangeCurrent,
        previous: weightChangePrevious,
        higherIsBetter: false,
      ),
      MonthlyMetric(
        kind: MonthlyMetricKind.workouts,
        current: current.workouts.hasData
            ? current.workouts.finished.toDouble()
            : null,
        previous: previous.workouts.hasData
            ? previous.workouts.finished.toDouble()
            : null,
        higherIsBetter: true,
      ),
      MonthlyMetric(
        kind: MonthlyMetricKind.nutritionDays,
        current: current.nutrition.hasData
            ? current.nutrition.loggedDays.toDouble()
            : null,
        previous: previous.nutrition.hasData
            ? previous.nutrition.loggedDays.toDouble()
            : null,
        higherIsBetter: true,
      ),
      MonthlyMetric(
        kind: MonthlyMetricKind.waterDaysAtGoal,
        current: current.water.hasGoal
            ? current.water.daysAchieved.toDouble()
            : null,
        previous: previous.water.hasGoal
            ? previous.water.daysAchieved.toDouble()
            : null,
        higherIsBetter: true,
      ),
      MonthlyMetric(
        kind: MonthlyMetricKind.sleepAverage,
        current: current.sleep.avgMinutes?.toDouble(),
        previous: previous.sleep.avgMinutes?.toDouble(),
        higherIsBetter: true,
      ),
    ];

    final insights = <InsightFact>[];
    void addDelta(
      MonthlyMetric metric, {
      required InsightKind up,
      required InsightKind down,
      num scale = 1,
    }) {
      final change = metric.change;
      if (change == null) return;
      final magnitude = (change * scale).abs();
      if (magnitude < 1) return;
      insights.add(
        InsightFact(change > 0 ? up : down, magnitude.round()),
      );
    }

    addDelta(
      metrics[1],
      up: InsightKind.workoutsUp,
      down: InsightKind.workoutsDown,
    );
    addDelta(
      metrics[2],
      up: InsightKind.nutritionUp,
      down: InsightKind.nutritionDown,
    );
    addDelta(
      metrics[3],
      up: InsightKind.waterUp,
      down: InsightKind.waterDown,
    );
    addDelta(
      metrics[4],
      up: InsightKind.sleepUp,
      down: InsightKind.sleepDown,
    );

    final weightChange = weightChangeCurrent;
    if (weightChange != null &&
        weightTarget != null &&
        weightCurrent != null &&
        weightMovedTowardTarget(
          changeKg: weightChange,
          currentKg: weightCurrent,
          targetKg: weightTarget,
        )) {
      insights.add(
        InsightFact(InsightKind.weightTowardGoal, weightChange.abs()),
      );
    }

    return MonthlyReport(
      monthStart: monthStart,
      monthEnd: current.end,
      previousMonthStart: previousMonthStart,
      metrics: metrics,
      insights: insights.take(4).toList(),
    );
  }
}

/// The week a weekly workout goal is measured over: Monday to today.
DateTime weekStart(DateTime today) {
  final day = DateTime(today.year, today.month, today.day);
  return day.subtract(Duration(days: day.weekday - 1));
}

int workoutsInWeek(List<DateTime> sessionStarts, DateTime today) {
  final start = weekStart(today);
  final end = DateTime(today.year, today.month, today.day + 1);
  return sessionStarts
      .where((value) => !value.isBefore(start) && value.isBefore(end))
      .length;
}

/// Keeps the weight-insight maths in one place and easy to read.
bool weightMovedTowardTarget({
  required double changeKg,
  required double currentKg,
  required double targetKg,
}) {
  if (changeKg.abs() < 0.05) return false;
  final targetIsLower = targetKg < currentKg;
  return targetIsLower ? changeKg < 0 : changeKg > 0;
}

/// Rounds a ratio for a progress bar that must never overshoot.
double clampRatio(double value) =>
    value.isNaN ? 0 : math.min(1, math.max(0, value));
