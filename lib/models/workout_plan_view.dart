/// Read-only views over a training day and its exercises.
///
/// The Bro Split keeps its own model (`bro_split_plan.dart`) and every other
/// split uses `workout_plan.dart`. Both models expose the same fields, so the
/// shared workout widgets render either one through these interfaces.
abstract class WorkoutDayView {
  int get dayNumber;
  String get dayEn;
  String get dayAr;
  String get titleEn;
  String get titleAr;
  bool get isRestDay;
  List<WorkoutExerciseView> get exercises;
  int get totalSets;
}

abstract class WorkoutExerciseView {
  String get nameEn;
  String get nameAr;
  String get muscleEn;
  String get muscleAr;
  String get equipmentEn;
  String get equipmentAr;
  int get sets;
  String get reps;
  int get restSeconds;
  String get imageAsset;
}
