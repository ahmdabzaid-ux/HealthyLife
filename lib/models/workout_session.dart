/// A saved workout session. Exercise names and targets are snapshotted so that
/// old history entries remain unchanged if a training plan is edited later.
enum WorkoutSessionStatus { inProgress, completed, partiallyCompleted }

class WorkoutSessionExercise {
  const WorkoutSessionExercise({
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
    this.imageAsset,
    this.isCompleted = false,
  });

  final String id;
  final String nameEn;
  final String nameAr;
  final String muscleEn;
  final String muscleAr;
  final String equipmentEn;
  final String equipmentAr;
  final int sets;
  final String reps;
  final int restSeconds;
  final String? imageAsset;
  final bool isCompleted;

  WorkoutSessionExercise copyWith({bool? isCompleted}) =>
      WorkoutSessionExercise(
        id: id,
        nameEn: nameEn,
        nameAr: nameAr,
        muscleEn: muscleEn,
        muscleAr: muscleAr,
        equipmentEn: equipmentEn,
        equipmentAr: equipmentAr,
        sets: sets,
        reps: reps,
        restSeconds: restSeconds,
        imageAsset: imageAsset,
        isCompleted: isCompleted ?? this.isCompleted,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'nameEn': nameEn,
    'nameAr': nameAr,
    'muscleEn': muscleEn,
    'muscleAr': muscleAr,
    'equipmentEn': equipmentEn,
    'equipmentAr': equipmentAr,
    'sets': sets,
    'reps': reps,
    'restSeconds': restSeconds,
    'imageAsset': imageAsset,
    'isCompleted': isCompleted,
  };

  factory WorkoutSessionExercise.fromJson(Map<String, dynamic> json) =>
      WorkoutSessionExercise(
        id: json['id'] as String? ?? '',
        nameEn: json['nameEn'] as String? ?? '',
        nameAr: json['nameAr'] as String? ?? '',
        muscleEn: json['muscleEn'] as String? ?? '',
        muscleAr: json['muscleAr'] as String? ?? '',
        equipmentEn: json['equipmentEn'] as String? ?? '',
        equipmentAr: json['equipmentAr'] as String? ?? '',
        sets: (json['sets'] as num?)?.toInt() ?? 0,
        reps: json['reps'] as String? ?? '',
        restSeconds: (json['restSeconds'] as num?)?.toInt() ?? 0,
        imageAsset: json['imageAsset'] as String?,
        isCompleted: json['isCompleted'] as bool? ?? false,
      );
}

class WorkoutSession {
  const WorkoutSession({
    required this.id,
    required this.splitId,
    required this.splitTitleEn,
    required this.splitTitleAr,
    required this.dayTitleEn,
    required this.dayTitleAr,
    required this.startedAt,
    required this.exercises,
    this.finishedAt,
    this.status = WorkoutSessionStatus.inProgress,
    this.calories,
  });

  final String id;
  final String splitId;
  final String splitTitleEn;
  final String splitTitleAr;
  final String dayTitleEn;
  final String dayTitleAr;
  final DateTime startedAt;
  final DateTime? finishedAt;
  final WorkoutSessionStatus status;
  final List<WorkoutSessionExercise> exercises;

  /// Calories a cardio session burned, when the user's weight was known.
  /// Strength sessions leave it null.
  final int? calories;

  int get completedExercises =>
      exercises.where((exercise) => exercise.isCompleted).length;

  int get totalExercises => exercises.length;

  double get completionRatio =>
      totalExercises == 0 ? 0 : completedExercises / totalExercises;

  WorkoutSession copyWith({
    DateTime? startedAt,
    DateTime? finishedAt,
    WorkoutSessionStatus? status,
    List<WorkoutSessionExercise>? exercises,
    bool clearFinishedAt = false,
    int? calories,
  }) => WorkoutSession(
    id: id,
    splitId: splitId,
    splitTitleEn: splitTitleEn,
    splitTitleAr: splitTitleAr,
    dayTitleEn: dayTitleEn,
    dayTitleAr: dayTitleAr,
    startedAt: startedAt ?? this.startedAt,
    finishedAt: clearFinishedAt ? null : (finishedAt ?? this.finishedAt),
    status: status ?? this.status,
    exercises: exercises ?? this.exercises,
    calories: calories ?? this.calories,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'splitId': splitId,
    'splitTitleEn': splitTitleEn,
    'splitTitleAr': splitTitleAr,
    'dayTitleEn': dayTitleEn,
    'dayTitleAr': dayTitleAr,
    'startedAt': startedAt.toIso8601String(),
    'finishedAt': finishedAt?.toIso8601String(),
    'status': status.name,
    'exercises': exercises.map((exercise) => exercise.toJson()).toList(),
    if (calories != null) 'calories': calories,
  };

  factory WorkoutSession.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status'] as String?;
    final parsedStatus = WorkoutSessionStatus.values.firstWhere(
      (status) => status.name == rawStatus,
      orElse: () => WorkoutSessionStatus.completed,
    );
    final rawExercises = json['exercises'];
    final exercises = rawExercises is List
        ? rawExercises
              .whereType<Map>()
              .map(
                (item) => WorkoutSessionExercise.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
        : <WorkoutSessionExercise>[];

    return WorkoutSession(
      id: json['id'] as String? ?? '',
      splitId: json['splitId'] as String? ?? '',
      splitTitleEn: json['splitTitleEn'] as String? ?? '',
      splitTitleAr: json['splitTitleAr'] as String? ?? '',
      dayTitleEn: json['dayTitleEn'] as String? ?? '',
      dayTitleAr: json['dayTitleAr'] as String? ?? '',
      startedAt:
          DateTime.tryParse(json['startedAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      finishedAt: DateTime.tryParse(json['finishedAt'] as String? ?? ''),
      status: parsedStatus,
      exercises: exercises,
      calories: json['calories'] as int?,
    );
  }
}
