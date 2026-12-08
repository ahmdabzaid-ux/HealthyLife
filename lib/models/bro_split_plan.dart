import 'workout_plan_view.dart';

/// A single exercise inside the Bro Split plan.
class BroSplitExercise implements WorkoutExerciseView {
  const BroSplitExercise({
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

/// One day in the weekly Bro Split schedule. Rest days have no exercises.
class BroSplitTrainingDay implements WorkoutDayView {
  const BroSplitTrainingDay({
    required this.id,
    required this.dayNumber,
    required this.dayEn,
    required this.dayAr,
    required this.titleEn,
    required this.titleAr,
    required this.focusEn,
    required this.focusAr,
    required this.isRestDay,
    this.exercises = const <BroSplitExercise>[],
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
  final List<BroSplitExercise> exercises;

  @override
  int get totalSets => exercises.fold<int>(0, (sum, item) => sum + item.sets);
}

class BroSplitPlan {
  BroSplitPlan._();

  static const String splitId = 'bro_split';
  static const String splitTitleEn = 'Bro Split';
  static const String splitTitleAr = 'برو سبليت';
  static const String heroImage = 'assets/workouts/bro_split.jpg';
  static const String levelEn = 'Intermediate';
  static const String levelAr = 'متوسط';

  static const List<BroSplitTrainingDay> days = <BroSplitTrainingDay>[
    BroSplitTrainingDay(
      id: 'monday_chest',
      dayNumber: 1,
      dayEn: 'Saturday',
      dayAr: 'السبت',
      titleEn: 'Chest Day',
      titleAr: 'تمارين الصدر',
      focusEn: 'Chest',
      focusAr: 'الصدر',
      isRestDay: false,
      exercises: <BroSplitExercise>[
        BroSplitExercise(
          id: 'barbell_bench_press',
          nameEn: 'Barbell Bench Press',
          nameAr: 'ضغط صدر بالبار على مقعد مستوٍ',
          muscleEn: 'Chest',
          muscleAr: 'الصدر',
          equipmentEn: 'Barbell + Bench',
          equipmentAr: 'بار + مقعد',
          sets: 3,
          reps: '6–10',
          restSeconds: 120,
          imageAsset: 'assets/workouts/exercises/barbell_bench_press.jpg',
        ),
        BroSplitExercise(
          id: 'incline_dumbbell_press',
          nameEn: 'Incline Dumbbell Press',
          nameAr: 'ضغط دمبل على مقعد مائل',
          muscleEn: 'Upper Chest',
          muscleAr: 'الصدر العلوي',
          equipmentEn: 'Dumbbells + Incline Bench',
          equipmentAr: 'دمبل + مقعد مائل',
          sets: 3,
          reps: '8–12',
          restSeconds: 90,
          imageAsset: 'assets/workouts/exercises/incline_dumbbell_press.jpg',
        ),
        BroSplitExercise(
          id: 'machine_chest_press',
          nameEn: 'Machine Chest Press',
          nameAr: 'ضغط الصدر بالجهاز',
          muscleEn: 'Chest',
          muscleAr: 'الصدر',
          equipmentEn: 'Chest Press Machine',
          equipmentAr: 'جهاز ضغط الصدر',
          sets: 2,
          reps: '10–12',
          restSeconds: 90,
          imageAsset: 'assets/workouts/exercises/machine_chest_press.jpg',
        ),
        BroSplitExercise(
          id: 'cable_chest_fly',
          nameEn: 'Cable Chest Fly',
          nameAr: 'تفتيح صدر بالكابل',
          muscleEn: 'Chest',
          muscleAr: 'الصدر',
          equipmentEn: 'Cable Machine',
          equipmentAr: 'جهاز كابل',
          sets: 2,
          reps: '12–15',
          restSeconds: 75,
          imageAsset: 'assets/workouts/exercises/cable_chest_fly.jpg',
        ),
      ],
    ),
    BroSplitTrainingDay(
      id: 'tuesday_back',
      dayNumber: 2,
      dayEn: 'Sunday',
      dayAr: 'الأحد',
      titleEn: 'Back Day',
      titleAr: 'تمارين الظهر',
      focusEn: 'Back',
      focusAr: 'الظهر',
      isRestDay: false,
      exercises: <BroSplitExercise>[
        BroSplitExercise(
          id: 'lat_pulldown',
          nameEn: 'Lat Pulldown',
          nameAr: 'سحب علوي للظهر',
          muscleEn: 'Latissimus Dorsi',
          muscleAr: 'العضلة الظهرية العريضة',
          equipmentEn: 'Lat Pulldown Machine',
          equipmentAr: 'جهاز السحب العلوي',
          sets: 3,
          reps: '8–12',
          restSeconds: 90,
          imageAsset: 'assets/workouts/exercises/lat_pulldown.jpg',
        ),
        BroSplitExercise(
          id: 'chest_supported_row',
          nameEn: 'Chest-Supported Row',
          nameAr: 'تجديف مع دعم الصدر',
          muscleEn: 'Mid Back',
          muscleAr: 'منتصف الظهر',
          equipmentEn: 'Chest-Supported Row Machine',
          equipmentAr: 'جهاز تجديف بدعم الصدر',
          sets: 3,
          reps: '8–12',
          restSeconds: 90,
          imageAsset: 'assets/workouts/exercises/chest_supported_row.jpg',
        ),
        BroSplitExercise(
          id: 'seated_cable_row',
          nameEn: 'Seated Cable Row',
          nameAr: 'تجديف بالكابل أثناء الجلوس',
          muscleEn: 'Mid Back',
          muscleAr: 'منتصف الظهر',
          equipmentEn: 'Cable Machine',
          equipmentAr: 'جهاز كابل',
          sets: 2,
          reps: '10–12',
          restSeconds: 90,
          imageAsset: 'assets/workouts/exercises/seated_cable_row.jpg',
        ),
        BroSplitExercise(
          id: 'straight_arm_pulldown',
          nameEn: 'Straight-Arm Pulldown',
          nameAr: 'سحب الكابل بذراعين مفرودتين',
          muscleEn: 'Latissimus Dorsi',
          muscleAr: 'العضلة الظهرية العريضة',
          equipmentEn: 'Cable + Straight Bar',
          equipmentAr: 'كابل + بار مستقيم',
          sets: 2,
          reps: '12–15',
          restSeconds: 75,
          imageAsset: 'assets/workouts/exercises/straight_arm_pulldown.jpg',
        ),
      ],
    ),
    BroSplitTrainingDay(
      id: 'wednesday_rest',
      dayNumber: 3,
      dayEn: 'Monday',
      dayAr: 'الاثنين',
      titleEn: 'Rest Day',
      titleAr: 'يوم راحة',
      focusEn: 'Recovery',
      focusAr: 'استشفاء',
      isRestDay: true,
    ),
    BroSplitTrainingDay(
      id: 'thursday_shoulders',
      dayNumber: 4,
      dayEn: 'Tuesday',
      dayAr: 'الثلاثاء',
      titleEn: 'Shoulders Day',
      titleAr: 'تمارين الكتف',
      focusEn: 'Shoulders',
      focusAr: 'الأكتاف',
      isRestDay: false,
      exercises: <BroSplitExercise>[
        BroSplitExercise(
          id: 'seated_dumbbell_shoulder_press',
          nameEn: 'Seated Dumbbell Shoulder Press',
          nameAr: 'ضغط كتف بالدمبل أثناء الجلوس',
          muscleEn: 'Front & Side Delts',
          muscleAr: 'الكتف الأمامي والجانبي',
          equipmentEn: 'Dumbbells + Bench',
          equipmentAr: 'دمبل + مقعد',
          sets: 3,
          reps: '8–10',
          restSeconds: 120,
          imageAsset:
              'assets/workouts/exercises/seated_dumbbell_shoulder_press.jpg',
        ),
        BroSplitExercise(
          id: 'dumbbell_lateral_raise',
          nameEn: 'Dumbbell Lateral Raise',
          nameAr: 'رفرفة جانبية بالدمبل',
          muscleEn: 'Side Delts',
          muscleAr: 'الكتف الجانبي',
          equipmentEn: 'Dumbbells',
          equipmentAr: 'دمبل',
          sets: 3,
          reps: '12–15',
          restSeconds: 60,
          imageAsset: 'assets/workouts/exercises/dumbbell_lateral_raise.jpg',
        ),
        BroSplitExercise(
          id: 'reverse_pec_deck',
          nameEn: 'Reverse Pec Deck',
          nameAr: 'رفرفة خلفية على جهاز الفراشة',
          muscleEn: 'Rear Delts',
          muscleAr: 'الكتف الخلفي',
          equipmentEn: 'Reverse Pec Deck Machine',
          equipmentAr: 'جهاز الفراشة العكسية',
          sets: 2,
          reps: '12–15',
          restSeconds: 75,
          imageAsset: 'assets/workouts/exercises/reverse_pec_deck.jpg',
        ),
        BroSplitExercise(
          id: 'face_pull',
          nameEn: 'Face Pull',
          nameAr: 'سحب الكابل للوجه',
          muscleEn: 'Rear Delts + Upper Back',
          muscleAr: 'الكتف الخلفي وأعلى الظهر',
          equipmentEn: 'Cable + Rope',
          equipmentAr: 'كابل + حبل',
          sets: 2,
          reps: '12–15',
          restSeconds: 75,
          imageAsset: 'assets/workouts/exercises/face_pull.jpg',
        ),
      ],
    ),
    BroSplitTrainingDay(
      id: 'friday_legs',
      dayNumber: 5,
      dayEn: 'Wednesday',
      dayAr: 'الأربعاء',
      titleEn: 'Legs Day',
      titleAr: 'تمارين الأرجل',
      focusEn: 'Quadriceps, Hamstrings & Glutes',
      focusAr: 'الفخذ الأمامي والخلفي والأرداف',
      isRestDay: false,
      exercises: <BroSplitExercise>[
        BroSplitExercise(
          id: 'barbell_back_squat',
          nameEn: 'Barbell Back Squat',
          nameAr: 'سكوات بالبار على الظهر',
          muscleEn: 'Quadriceps + Glutes',
          muscleAr: 'الفخذ الأمامي والأرداف',
          equipmentEn: 'Barbell + Squat Rack',
          equipmentAr: 'بار + حامل سكوات',
          sets: 3,
          reps: '6–10',
          restSeconds: 120,
          imageAsset: 'assets/workouts/exercises/barbell_back_squat.jpg',
        ),
        BroSplitExercise(
          id: 'leg_press',
          nameEn: 'Leg Press',
          nameAr: 'ضغط الأرجل بالجهاز',
          muscleEn: 'Quadriceps',
          muscleAr: 'الفخذ الأمامي',
          equipmentEn: 'Leg Press Machine',
          equipmentAr: 'جهاز ضغط الأرجل',
          sets: 2,
          reps: '10–12',
          restSeconds: 90,
          imageAsset: 'assets/workouts/exercises/leg_press.jpg',
        ),
        BroSplitExercise(
          id: 'romanian_deadlift',
          nameEn: 'Romanian Deadlift',
          nameAr: 'رفعة رومانية',
          muscleEn: 'Hamstrings + Glutes',
          muscleAr: 'الفخذ الخلفي والأرداف',
          equipmentEn: 'Barbell',
          equipmentAr: 'بار',
          sets: 3,
          reps: '8–10',
          restSeconds: 120,
          imageAsset: 'assets/workouts/exercises/romanian_deadlift.jpg',
        ),
        BroSplitExercise(
          id: 'seated_leg_curl',
          nameEn: 'Seated Leg Curl',
          nameAr: 'ثني الأرجل أثناء الجلوس',
          muscleEn: 'Hamstrings',
          muscleAr: 'الفخذ الخلفي',
          equipmentEn: 'Seated Leg Curl Machine',
          equipmentAr: 'جهاز ثني الأرجل أثناء الجلوس',
          sets: 2,
          reps: '10–12',
          restSeconds: 75,
          imageAsset: 'assets/workouts/exercises/seated_leg_curl.jpg',
        ),
        BroSplitExercise(
          id: 'standing_calf_raise',
          nameEn: 'Standing Calf Raise',
          nameAr: 'رفع السمانة أثناء الوقوف',
          muscleEn: 'Calves',
          muscleAr: 'السمانة',
          equipmentEn: 'Calf Raise Machine',
          equipmentAr: 'جهاز السمانة',
          sets: 3,
          reps: '12–15',
          restSeconds: 60,
          imageAsset: 'assets/workouts/exercises/standing_calf_raise.jpg',
        ),
      ],
    ),
    BroSplitTrainingDay(
      id: 'saturday_arms',
      dayNumber: 6,
      dayEn: 'Thursday',
      dayAr: 'الخميس',
      titleEn: 'Arms Day',
      titleAr: 'تمارين الذراع',
      focusEn: 'Biceps & Triceps',
      focusAr: 'البايسبس والترايسبس',
      isRestDay: false,
      exercises: <BroSplitExercise>[
        BroSplitExercise(
          id: 'ez_bar_curl',
          nameEn: 'EZ Bar Curl',
          nameAr: 'ثني الذراع ببار EZ',
          muscleEn: 'Biceps',
          muscleAr: 'البايسبس',
          equipmentEn: 'EZ Bar',
          equipmentAr: 'بار EZ',
          sets: 3,
          reps: '8–12',
          restSeconds: 75,
          imageAsset: 'assets/workouts/exercises/ez_bar_curl.jpg',
        ),
        BroSplitExercise(
          id: 'incline_dumbbell_curl',
          nameEn: 'Incline Dumbbell Curl',
          nameAr: 'ثني الذراع بالدمبل على مقعد مائل',
          muscleEn: 'Biceps',
          muscleAr: 'البايسبس',
          equipmentEn: 'Dumbbells + Incline Bench',
          equipmentAr: 'دمبل + مقعد مائل',
          sets: 2,
          reps: '10–12',
          restSeconds: 60,
          imageAsset: 'assets/workouts/exercises/incline_dumbbell_curl.jpg',
        ),
        BroSplitExercise(
          id: 'hammer_curl',
          nameEn: 'Hammer Curl',
          nameAr: 'هامر كيرل',
          muscleEn: 'Biceps + Brachialis',
          muscleAr: 'البايسبس والعضلة العضدية',
          equipmentEn: 'Dumbbells',
          equipmentAr: 'دمبل',
          sets: 2,
          reps: '10–12',
          restSeconds: 60,
          imageAsset: 'assets/workouts/exercises/hammer_curl.jpg',
        ),
        BroSplitExercise(
          id: 'rope_triceps_pushdown',
          nameEn: 'Rope Triceps Pushdown',
          nameAr: 'دفع الحبل للترايسبس لأسفل',
          muscleEn: 'Triceps',
          muscleAr: 'الترايسبس',
          equipmentEn: 'Cable + Rope',
          equipmentAr: 'كابل + حبل',
          sets: 3,
          reps: '10–12',
          restSeconds: 75,
          imageAsset: 'assets/workouts/exercises/rope_triceps_pushdown.jpg',
        ),
        BroSplitExercise(
          id: 'overhead_cable_triceps_extension',
          nameEn: 'Overhead Cable Triceps Extension',
          nameAr: 'مد الترايسبس بالكابل فوق الرأس',
          muscleEn: 'Triceps',
          muscleAr: 'الترايسبس',
          equipmentEn: 'Cable + Rope',
          equipmentAr: 'كابل + حبل',
          sets: 2,
          reps: '10–12',
          restSeconds: 60,
          imageAsset:
              'assets/workouts/exercises/overhead_cable_triceps_extension.jpg',
        ),
      ],
    ),
    BroSplitTrainingDay(
      id: 'sunday_rest',
      dayNumber: 7,
      dayEn: 'Friday',
      dayAr: 'الجمعة',
      titleEn: 'Rest Day',
      titleAr: 'يوم راحة',
      focusEn: 'Recovery',
      focusAr: 'استشفاء',
      isRestDay: true,
    ),
  ];

  static List<BroSplitTrainingDay> get trainingDays =>
      days.where((day) => !day.isRestDay).toList(growable: false);

  static int get totalExercises =>
      trainingDays.fold<int>(0, (sum, day) => sum + day.exercises.length);

  static int get totalSets =>
      trainingDays.fold<int>(0, (sum, day) => sum + day.totalSets);
}
