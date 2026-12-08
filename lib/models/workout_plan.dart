import 'workout_plan_view.dart';

/// Shared data model for a complete training-split plan.
///
/// The Bro Split keeps its own model (`bro_split_plan.dart`) because it was the
/// first implemented plan. Every other split uses these classes so that a
/// single set of screens can render any plan from the catalogue.
class WorkoutPlanExercise implements WorkoutExerciseView {
  const WorkoutPlanExercise({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.muscleEn,
    required this.muscleAr,
    required this.equipmentEn,
    required this.equipmentAr,
    required this.sets,
    required this.reps,
    required this.restSeconds,
    required this.imageAsset,
  });

  final String id;
  @override
  final String nameEn;
  @override
  final String nameAr;
  @override
  final String muscleEn;
  @override
  final String muscleAr;
  @override
  final String equipmentEn;
  @override
  final String equipmentAr;
  @override
  final int sets;
  @override
  final String reps;
  @override
  final int restSeconds;
  @override
  final String imageAsset;
}

/// One day in a weekly plan. Rest days carry no exercises.
class WorkoutPlanDay implements WorkoutDayView {
  const WorkoutPlanDay({
    required this.id,
    required this.dayNumber,
    required this.dayEn,
    required this.dayAr,
    required this.titleEn,
    required this.titleAr,
    required this.focusEn,
    required this.focusAr,
    required this.isRestDay,
    this.exercises = const <WorkoutPlanExercise>[],
  });

  final String id;
  @override
  final int dayNumber;
  @override
  final String dayEn;
  @override
  final String dayAr;
  @override
  final String titleEn;
  @override
  final String titleAr;
  final String focusEn;
  final String focusAr;
  @override
  final bool isRestDay;
  @override
  final List<WorkoutPlanExercise> exercises;

  @override
  int get totalSets => exercises.fold<int>(0, (sum, item) => sum + item.sets);
}

/// A full split: identity, cover copy and the seven-day schedule.
class WorkoutPlan {
  const WorkoutPlan({
    required this.splitId,
    required this.titleEn,
    required this.titleAr,
    required this.heroImage,
    required this.levelEn,
    required this.levelAr,
    required this.focusLabelEn,
    required this.focusLabelAr,
    required this.taglineEn,
    required this.taglineAr,
    required this.descriptionEn,
    required this.descriptionAr,
    required this.scheduleNoteEn,
    required this.scheduleNoteAr,
    required this.days,
  });

  final String splitId;
  final String titleEn;
  final String titleAr;
  final String heroImage;
  final String levelEn;
  final String levelAr;
  final String focusLabelEn;
  final String focusLabelAr;
  final String taglineEn;
  final String taglineAr;
  final String descriptionEn;
  final String descriptionAr;
  final String scheduleNoteEn;
  final String scheduleNoteAr;
  final List<WorkoutPlanDay> days;

  List<WorkoutPlanDay> get trainingDays =>
      days.where((day) => !day.isRestDay).toList(growable: false);

  int get trainingDaysPerWeek => trainingDays.length;

  int get restDaysPerWeek => days.length - trainingDaysPerWeek;

  int get totalExercises =>
      trainingDays.fold<int>(0, (sum, day) => sum + day.exercises.length);

  int get totalSets =>
      trainingDays.fold<int>(0, (sum, day) => sum + day.totalSets);
}
