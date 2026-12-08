import 'package:flutter/material.dart';

import '../../models/bro_split_plan.dart';
import '../../models/workout_plan.dart';
import '../../services/workout_catalog.dart';
import '../../services/workout_plan_catalog.dart';
import '../../services/workout_plan_selection_repository.dart';
import 'bro_split_day_screen.dart';
import 'bro_split_overview_screen.dart';
import 'workout_plan_day_screen.dart';
import 'workout_plan_overview_screen.dart';
import 'workout_splits_screen.dart';
import '../../services/app_feedback.dart';

/// The plan the user picked, and the day that plan holds for today.
///
/// A plan's days carry their weekday name, so today's day is the one whose name
/// matches today. Nothing is inferred from how much the user has trained.
class ActivePlanDay {
  const ActivePlanDay({
    required this.splitId,
    required this.titleEn,
    required this.titleAr,
    required this.dayTitleEn,
    required this.dayTitleAr,
    required this.isRestDay,
    required this.exerciseCount,
    this.plan,
    this.planDay,
    this.broDay,
  });

  final String splitId;
  final String titleEn;
  final String titleAr;
  final String dayTitleEn;
  final String dayTitleAr;
  final bool isRestDay;
  final int exerciseCount;

  final WorkoutPlan? plan;
  final WorkoutPlanDay? planDay;
  final BroSplitTrainingDay? broDay;
}

const List<String> _weekdaysEn = <String>[
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// Reads the selected split and returns the day it schedules for [today].
///
/// Null when no plan is selected, or when the selected split has no plan yet.
Future<ActivePlanDay?> loadActivePlanDay({DateTime? today}) async {
  final String? selected;
  try {
    selected = await WorkoutPlanSelectionRepository().getSelectedSplitId();
  } catch (error) {
    AppLog.warn('lib/screens/workouts/workout_active_plan.dart', error);
    return null;
  }
  if (selected == null || selected.isEmpty) return null;

  final now = today ?? DateTime.now();
  final weekday = _weekdaysEn[now.weekday - 1];

  if (selected == BroSplitPlan.splitId) {
    if (BroSplitPlan.days.isEmpty) return null;
    final BroSplitTrainingDay day = BroSplitPlan.days.firstWhere(
      (item) => item.dayEn == weekday,
      orElse: () => BroSplitPlan.days.first,
    );
    final split = WorkoutCatalog.splits.firstWhere(
      (item) => item.id == selected,
      orElse: () => WorkoutCatalog.splits.first,
    );
    return ActivePlanDay(
      splitId: selected,
      titleEn: split.titleEn,
      titleAr: split.titleAr,
      dayTitleEn: day.titleEn,
      dayTitleAr: day.titleAr,
      isRestDay: day.isRestDay,
      exerciseCount: day.exercises.length,
      broDay: day,
    );
  }

  final WorkoutPlan? plan = WorkoutPlanCatalog.planFor(selected);
  if (plan == null || plan.days.isEmpty) return null;
  final WorkoutPlanDay day = plan.days.firstWhere(
    (item) => item.dayEn == weekday,
    orElse: () => plan.days.first,
  );
  return ActivePlanDay(
    splitId: selected,
    titleEn: plan.titleEn,
    titleAr: plan.titleAr,
    dayTitleEn: day.titleEn,
    dayTitleAr: day.titleAr,
    isRestDay: day.isRestDay,
    exerciseCount: day.exercises.length,
    plan: plan,
    planDay: day,
  );
}

/// Opens today's day of the active plan. A rest day opens the plan itself.
Future<void> openActivePlanDay(
  BuildContext context,
  ActivePlanDay active,
) async {
  final Widget screen;
  if (active.isRestDay) {
    screen = active.broDay != null
        ? const BroSplitOverviewScreen()
        : WorkoutPlanOverviewScreen(plan: active.plan!);
  } else if (active.broDay != null) {
    screen = BroSplitDayScreen(day: active.broDay!);
  } else {
    screen = WorkoutPlanDayScreen(plan: active.plan!, day: active.planDay!);
  }
  await Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => screen));
}

/// Opens the one place a plan is chosen or changed.
Future<void> openPlanCatalogue(BuildContext context) async {
  await Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const WorkoutSplitsScreen()));
}
