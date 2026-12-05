import 'workout_plan.dart';

/// Push / Pull / Legs: muscles grouped by movement pattern, each pattern
/// trained twice a week.
class PushPullLegsPlan {
  PushPullLegsPlan._();

  static const String splitId = 'push_pull_legs';

  static const WorkoutPlan plan = WorkoutPlan(
    splitId: splitId,
    titleEn: 'Push / Pull / Legs',
    titleAr: 'Push / Pull / Legs',
    heroImage: 'assets/workouts/push_pull_legs.jpg',
    levelEn: 'Intermediate',
    levelAr: 'متوسط',
    focusLabelEn: 'Push / Pull',
    focusLabelAr: 'دفع وسحب',
    taglineEn: 'Push, pull and leg sessions, each done twice a week',
    taglineAr: 'أيام دفع وسحب وأرجل، كل منها مرتين أسبوعيًا',
    descriptionEn:
        'Groups training by movement pattern instead of by single muscle: '
        'pushing muscles (chest, shoulders, triceps) on one day, pulling '
        'muscles (back, rear delts, biceps) on the next, then legs. The cycle '
        'repeats twice a week with a rest day between the two rounds.',
    descriptionAr:
        'تقسّم التدريب حسب حركة الجسم بدلًا من عضلة واحدة: عضلات الدفع '
        '(الصدر والكتف والترايسبس) في يوم، وعضلات السحب (الظهر والكتف الخلفي '
        'والبايسبس) في اليوم التالي، ثم الأرجل. الدورة تتكرر مرتين أسبوعيًا مع '
        'يوم راحة بين الجولتين.',
    scheduleNoteEn:
        'Six training days and one rest day. Each movement pattern is trained '
        'twice a week, so keep two sessions of the same pattern apart.',
    scheduleNoteAr:
        'ستة أيام تدريب ويوم راحة واحد. كل نمط حركة يتدرب مرتين أسبوعيًا، فاترك '
        'مسافة بين جلستين من نفس النوع.',
    days: <WorkoutPlanDay>[
      WorkoutPlanDay(
        id: 'sat_push_a',
        dayNumber: 1,
        dayEn: 'Saturday', dayAr: 'السبت',
        titleEn: 'Push Day', titleAr: 'يوم الدفع',
        focusEn: 'Chest, Shoulders & Triceps', focusAr: 'الصدر والكتف والترايسبس', isRestDay: false,
        exercises: <WorkoutPlanExercise>[
          WorkoutPlanExercise(id: 'ppl_bench_press', nameEn: 'Barbell Bench Press', nameAr: 'ضغط صدر بالبار على مقعد مستوٍ', muscleEn: 'Chest', muscleAr: 'الصدر', equipmentEn: 'Barbell + Bench', equipmentAr: 'بار + مقعد', sets: 4, reps: '6–10', restSeconds: 120, imageAsset: 'assets/workouts/exercises/barbell_bench_press.jpg'),
          WorkoutPlanExercise(id: 'ppl_shoulder_press', nameEn: 'Seated Dumbbell Shoulder Press', nameAr: 'ضغط كتف بالدمبل أثناء الجلوس', muscleEn: 'Front & Side Delts', muscleAr: 'الكتف الأمامي والجانبي', equipmentEn: 'Dumbbells + Bench', equipmentAr: 'دمبل + مقعد', sets: 3, reps: '8–10', restSeconds: 120, imageAsset: 'assets/workouts/exercises/seated_dumbbell_shoulder_press.jpg'),
          WorkoutPlanExercise(id: 'ppl_incline_press', nameEn: 'Incline Dumbbell Press', nameAr: 'ضغط دمبل على مقعد مائل', muscleEn: 'Upper Chest', muscleAr: 'الصدر العلوي', equipmentEn: 'Dumbbells + Incline Bench', equipmentAr: 'دمبل + مقعد مائل', sets: 3, reps: '8–12', restSeconds: 90, imageAsset: 'assets/workouts/exercises/incline_dumbbell_press.jpg'),
          WorkoutPlanExercise(id: 'ppl_lateral_raise', nameEn: 'Dumbbell Lateral Raise', nameAr: 'رفرفة جانبية بالدمبل', muscleEn: 'Side Delts', muscleAr: 'الكتف الجانبي', equipmentEn: 'Dumbbells', equipmentAr: 'دمبل', sets: 3, reps: '12–15', restSeconds: 60, imageAsset: 'assets/workouts/exercises/dumbbell_lateral_raise.jpg'),
          WorkoutPlanExercise(id: 'ppl_rope_pushdown', nameEn: 'Rope Triceps Pushdown', nameAr: 'دفع الحبل للترايسبس لأسفل', muscleEn: 'Triceps', muscleAr: 'الترايسبس', equipmentEn: 'Cable + Rope', equipmentAr: 'كابل + حبل', sets: 3, reps: '10–12', restSeconds: 75, imageAsset: 'assets/workouts/exercises/rope_triceps_pushdown.jpg'),
          WorkoutPlanExercise(id: 'ppl_overhead_extension', nameEn: 'Overhead Cable Triceps Extension', nameAr: 'مد الترايسبس بالكابل فوق الرأس', muscleEn: 'Triceps', muscleAr: 'الترايسبس', equipmentEn: 'Cable + Rope', equipmentAr: 'كابل + حبل', sets: 2, reps: '10–12', restSeconds: 60, imageAsset: 'assets/workouts/exercises/overhead_cable_triceps_extension.jpg'),
        ],
      ),
      WorkoutPlanDay(
        id: 'sun_pull_a',
        dayNumber: 2,
        dayEn: 'Sunday', dayAr: 'الأحد',
        titleEn: 'Pull Day', titleAr: 'يوم السحب',
        focusEn: 'Back, Rear Delts & Biceps', focusAr: 'الظهر والكتف الخلفي والبايسبس', isRestDay: false,
        exercises: <WorkoutPlanExercise>[
          WorkoutPlanExercise(id: 'ppl_pullup', nameEn: 'Pull-Up', nameAr: 'العقلة', muscleEn: 'Latissimus Dorsi', muscleAr: 'العضلة الظهرية العريضة', equipmentEn: 'Pull-Up Bar', equipmentAr: 'بار عقلة', sets: 4, reps: '6–10', restSeconds: 120, imageAsset: 'assets/workouts/exercises/pullup_back.jpg'),
          WorkoutPlanExercise(id: 'ppl_supported_row', nameEn: 'Chest-Supported Row', nameAr: 'تجديف مع دعم الصدر', muscleEn: 'Mid Back', muscleAr: 'منتصف الظهر', equipmentEn: 'Chest-Supported Row Machine', equipmentAr: 'جهاز تجديف بدعم الصدر', sets: 3, reps: '8–12', restSeconds: 90, imageAsset: 'assets/workouts/exercises/chest_supported_row.jpg'),
          WorkoutPlanExercise(id: 'ppl_lat_pulldown', nameEn: 'Lat Pulldown', nameAr: 'سحب علوي للظهر', muscleEn: 'Latissimus Dorsi', muscleAr: 'العضلة الظهرية العريضة', equipmentEn: 'Lat Pulldown Machine', equipmentAr: 'جهاز السحب العلوي', sets: 3, reps: '10–12', restSeconds: 75, imageAsset: 'assets/workouts/exercises/lat_pulldown.jpg'),
          WorkoutPlanExercise(id: 'ppl_face_pull', nameEn: 'Face Pull', nameAr: 'سحب الكابل للوجه', muscleEn: 'Rear Delts + Upper Back', muscleAr: 'الكتف الخلفي وأعلى الظهر', equipmentEn: 'Cable + Rope', equipmentAr: 'كابل + حبل', sets: 3, reps: '12–15', restSeconds: 60, imageAsset: 'assets/workouts/exercises/face_pull.jpg'),
          WorkoutPlanExercise(id: 'ppl_ez_bar_curl', nameEn: 'EZ Bar Curl', nameAr: 'ثني الذراع ببار EZ', muscleEn: 'Biceps', muscleAr: 'البايسبس', equipmentEn: 'EZ Bar', equipmentAr: 'بار EZ', sets: 3, reps: '8–12', restSeconds: 75, imageAsset: 'assets/workouts/exercises/ez_bar_curl.jpg'),
          WorkoutPlanExercise(id: 'ppl_hammer_curl', nameEn: 'Hammer Curl', nameAr: 'هامر كيرل', muscleEn: 'Biceps + Brachialis', muscleAr: 'البايسبس والعضلة العضدية', equipmentEn: 'Dumbbells', equipmentAr: 'دمبل', sets: 2, reps: '10–12', restSeconds: 60, imageAsset: 'assets/workouts/exercises/hammer_curl.jpg'),
        ],
      ),
      WorkoutPlanDay(
        id: 'mon_legs_a',
        dayNumber: 3,
        dayEn: 'Monday', dayAr: 'الاثنين',
        titleEn: 'Legs Day', titleAr: 'تمارين الأرجل',
        focusEn: 'Quadriceps, Hamstrings & Calves', focusAr: 'الفخذ الأمامي والخلفي والسمانة', isRestDay: false,
        exercises: <WorkoutPlanExercise>[
          WorkoutPlanExercise(id: 'ppl_back_squat', nameEn: 'Barbell Back Squat', nameAr: 'سكوات بالبار على الظهر', muscleEn: 'Quadriceps + Glutes', muscleAr: 'الفخذ الأمامي والأرداف', equipmentEn: 'Barbell + Squat Rack', equipmentAr: 'بار + حامل سكوات', sets: 4, reps: '6–10', restSeconds: 150, imageAsset: 'assets/workouts/exercises/barbell_back_squat.jpg'),
          WorkoutPlanExercise(id: 'ppl_leg_press', nameEn: 'Leg Press', nameAr: 'ضغط الأرجل بالجهاز', muscleEn: 'Quadriceps', muscleAr: 'الفخذ الأمامي', equipmentEn: 'Leg Press Machine', equipmentAr: 'جهاز ضغط الأرجل', sets: 3, reps: '10–12', restSeconds: 120, imageAsset: 'assets/workouts/exercises/leg_press.jpg'),
          WorkoutPlanExercise(id: 'ppl_romanian_deadlift', nameEn: 'Romanian Deadlift', nameAr: 'رفعة رومانية', muscleEn: 'Hamstrings + Glutes', muscleAr: 'الفخذ الخلفي والأرداف', equipmentEn: 'Barbell', equipmentAr: 'بار', sets: 3, reps: '8–10', restSeconds: 120, imageAsset: 'assets/workouts/exercises/romanian_deadlift.jpg'),
          WorkoutPlanExercise(id: 'ppl_leg_curl', nameEn: 'Seated Leg Curl', nameAr: 'ثني الأرجل أثناء الجلوس', muscleEn: 'Hamstrings', muscleAr: 'الفخذ الخلفي', equipmentEn: 'Seated Leg Curl Machine', equipmentAr: 'جهاز ثني الأرجل أثناء الجلوس', sets: 3, reps: '10–12', restSeconds: 75, imageAsset: 'assets/workouts/exercises/seated_leg_curl.jpg'),
          WorkoutPlanExercise(id: 'ppl_calf_raise', nameEn: 'Standing Calf Raise', nameAr: 'رفع السمانة أثناء الوقوف', muscleEn: 'Calves', muscleAr: 'السمانة', equipmentEn: 'Calf Raise Machine', equipmentAr: 'جهاز السمانة', sets: 4, reps: '12–15', restSeconds: 60, imageAsset: 'assets/workouts/exercises/standing_calf_raise.jpg'),
        ],
      ),
      WorkoutPlanDay(
        id: 'tue_rest',
        dayNumber: 4,
        dayEn: 'Tuesday', dayAr: 'الثلاثاء',
        titleEn: 'Rest Day', titleAr: 'يوم راحة',
        focusEn: 'Recovery', focusAr: 'استشفاء', isRestDay: true,
      ),
      WorkoutPlanDay(
        id: 'wed_push_b',
        dayNumber: 5,
        dayEn: 'Wednesday', dayAr: 'الأربعاء',
        titleEn: 'Push Day B', titleAr: 'يوم الدفع ب',
        focusEn: 'Chest, Shoulders & Triceps', focusAr: 'الصدر والكتف والترايسبس', isRestDay: false,
        exercises: <WorkoutPlanExercise>[
          WorkoutPlanExercise(id: 'ppl_incline_press_b', nameEn: 'Incline Dumbbell Press', nameAr: 'ضغط دمبل على مقعد مائل', muscleEn: 'Upper Chest', muscleAr: 'الصدر العلوي', equipmentEn: 'Dumbbells + Incline Bench', equipmentAr: 'دمبل + مقعد مائل', sets: 4, reps: '8–12', restSeconds: 90, imageAsset: 'assets/workouts/exercises/incline_press.jpg'),
          WorkoutPlanExercise(id: 'ppl_machine_chest_press', nameEn: 'Machine Chest Press', nameAr: 'ضغط الصدر بالجهاز', muscleEn: 'Chest', muscleAr: 'الصدر', equipmentEn: 'Chest Press Machine', equipmentAr: 'جهاز ضغط الصدر', sets: 3, reps: '10–12', restSeconds: 90, imageAsset: 'assets/workouts/exercises/machine_chest_press.jpg'),
          WorkoutPlanExercise(id: 'ppl_cable_fly', nameEn: 'Cable Chest Fly', nameAr: 'تفتيح صدر بالكابل', muscleEn: 'Chest', muscleAr: 'الصدر', equipmentEn: 'Cable Machine', equipmentAr: 'جهاز كابل', sets: 3, reps: '12–15', restSeconds: 60, imageAsset: 'assets/workouts/exercises/cable_chest_fly.jpg'),
          WorkoutPlanExercise(id: 'ppl_shoulder_press_b', nameEn: 'Seated Dumbbell Shoulder Press', nameAr: 'ضغط كتف بالدمبل أثناء الجلوس', muscleEn: 'Front & Side Delts', muscleAr: 'الكتف الأمامي والجانبي', equipmentEn: 'Dumbbells + Bench', equipmentAr: 'دمبل + مقعد', sets: 3, reps: '10–12', restSeconds: 90, imageAsset: 'assets/workouts/exercises/seated_dumbbell_shoulder_press.jpg'),
          WorkoutPlanExercise(id: 'ppl_lateral_raise_b', nameEn: 'Dumbbell Lateral Raise', nameAr: 'رفرفة جانبية بالدمبل', muscleEn: 'Side Delts', muscleAr: 'الكتف الجانبي', equipmentEn: 'Dumbbells', equipmentAr: 'دمبل', sets: 3, reps: '12–15', restSeconds: 60, imageAsset: 'assets/workouts/exercises/dumbbell_lateral_raise.jpg'),
          WorkoutPlanExercise(id: 'ppl_rope_pushdown_b', nameEn: 'Rope Triceps Pushdown', nameAr: 'دفع الحبل للترايسبس لأسفل', muscleEn: 'Triceps', muscleAr: 'الترايسبس', equipmentEn: 'Cable + Rope', equipmentAr: 'كابل + حبل', sets: 3, reps: '12–15', restSeconds: 60, imageAsset: 'assets/workouts/exercises/rope_triceps_pushdown.jpg'),
        ],
      ),
      WorkoutPlanDay(
        id: 'thu_pull_b',
        dayNumber: 6,
        dayEn: 'Thursday', dayAr: 'الخميس',
        titleEn: 'Pull Day B', titleAr: 'يوم السحب ب',
        focusEn: 'Back, Rear Delts & Biceps', focusAr: 'الظهر والكتف الخلفي والبايسبس', isRestDay: false,
        exercises: <WorkoutPlanExercise>[
          WorkoutPlanExercise(id: 'ppl_lat_pulldown_b', nameEn: 'Lat Pulldown', nameAr: 'سحب علوي للظهر', muscleEn: 'Latissimus Dorsi', muscleAr: 'العضلة الظهرية العريضة', equipmentEn: 'Lat Pulldown Machine', equipmentAr: 'جهاز السحب العلوي', sets: 4, reps: '8–12', restSeconds: 90, imageAsset: 'assets/workouts/exercises/lat_pulldown.jpg'),
          WorkoutPlanExercise(id: 'ppl_cable_row', nameEn: 'Cable Row', nameAr: 'تجديف بالكابل', muscleEn: 'Mid Back', muscleAr: 'منتصف الظهر', equipmentEn: 'Cable Machine', equipmentAr: 'جهاز كابل', sets: 3, reps: '8–12', restSeconds: 90, imageAsset: 'assets/workouts/exercises/cable_row.jpg'),
          WorkoutPlanExercise(id: 'ppl_straight_arm_pulldown', nameEn: 'Straight-Arm Pulldown', nameAr: 'سحب الكابل بذراعين مفرودتين', muscleEn: 'Latissimus Dorsi', muscleAr: 'العضلة الظهرية العريضة', equipmentEn: 'Cable + Straight Bar', equipmentAr: 'كابل + بار مستقيم', sets: 3, reps: '12–15', restSeconds: 60, imageAsset: 'assets/workouts/exercises/straight_arm_pulldown.jpg'),
          WorkoutPlanExercise(id: 'ppl_reverse_pec_deck', nameEn: 'Reverse Pec Deck', nameAr: 'رفرفة خلفية على جهاز الفراشة', muscleEn: 'Rear Delts', muscleAr: 'الكتف الخلفي', equipmentEn: 'Reverse Pec Deck Machine', equipmentAr: 'جهاز الفراشة العكسية', sets: 3, reps: '12–15', restSeconds: 60, imageAsset: 'assets/workouts/exercises/reverse_pec_deck.jpg'),
          WorkoutPlanExercise(id: 'ppl_incline_curl', nameEn: 'Incline Dumbbell Curl', nameAr: 'ثني الذراع بالدمبل على مقعد مائل', muscleEn: 'Biceps', muscleAr: 'البايسبس', equipmentEn: 'Dumbbells + Incline Bench', equipmentAr: 'دمبل + مقعد مائل', sets: 3, reps: '10–12', restSeconds: 60, imageAsset: 'assets/workouts/exercises/incline_dumbbell_curl.jpg'),
          WorkoutPlanExercise(id: 'ppl_hammer_curl_b', nameEn: 'Hammer Curl', nameAr: 'هامر كيرل', muscleEn: 'Biceps + Brachialis', muscleAr: 'البايسبس والعضلة العضدية', equipmentEn: 'Dumbbells', equipmentAr: 'دمبل', sets: 2, reps: '10–12', restSeconds: 60, imageAsset: 'assets/workouts/exercises/hammer_curl.jpg'),
        ],
      ),
      WorkoutPlanDay(
        id: 'fri_legs_b',
        dayNumber: 7,
        dayEn: 'Friday', dayAr: 'الجمعة',
        titleEn: 'Legs Day B', titleAr: 'تمارين الأرجل ب',
        focusEn: 'Hamstrings, Glutes & Calves', focusAr: 'الفخذ الخلفي والأرداف والسمانة', isRestDay: false,
        exercises: <WorkoutPlanExercise>[
          WorkoutPlanExercise(id: 'ppl_squat_b', nameEn: 'Barbell Squat', nameAr: 'سكوات بالبار', muscleEn: 'Quadriceps + Glutes', muscleAr: 'الفخذ الأمامي والأرداف', equipmentEn: 'Barbell + Squat Rack', equipmentAr: 'بار + حامل سكوات', sets: 3, reps: '8–10', restSeconds: 150, imageAsset: 'assets/workouts/exercises/barbell_squat.jpg'),
          WorkoutPlanExercise(id: 'ppl_romanian_deadlift_b', nameEn: 'Romanian Deadlift', nameAr: 'رفعة رومانية', muscleEn: 'Hamstrings + Glutes', muscleAr: 'الفخذ الخلفي والأرداف', equipmentEn: 'Barbell', equipmentAr: 'بار', sets: 4, reps: '8–10', restSeconds: 120, imageAsset: 'assets/workouts/exercises/romanian_deadlift.jpg'),
          WorkoutPlanExercise(id: 'ppl_leg_press_b', nameEn: 'Leg Press', nameAr: 'ضغط الأرجل بالجهاز', muscleEn: 'Quadriceps', muscleAr: 'الفخذ الأمامي', equipmentEn: 'Leg Press Machine', equipmentAr: 'جهاز ضغط الأرجل', sets: 4, reps: '10–15', restSeconds: 120, imageAsset: 'assets/workouts/exercises/leg_press.jpg'),
          WorkoutPlanExercise(id: 'ppl_leg_curl_b', nameEn: 'Seated Leg Curl', nameAr: 'ثني الأرجل أثناء الجلوس', muscleEn: 'Hamstrings', muscleAr: 'الفخذ الخلفي', equipmentEn: 'Seated Leg Curl Machine', equipmentAr: 'جهاز ثني الأرجل أثناء الجلوس', sets: 4, reps: '10–12', restSeconds: 75, imageAsset: 'assets/workouts/exercises/seated_leg_curl.jpg'),
          WorkoutPlanExercise(id: 'ppl_calf_raise_b', nameEn: 'Standing Calf Raise', nameAr: 'رفع السمانة أثناء الوقوف', muscleEn: 'Calves', muscleAr: 'السمانة', equipmentEn: 'Calf Raise Machine', equipmentAr: 'جهاز السمانة', sets: 4, reps: '15–20', restSeconds: 60, imageAsset: 'assets/workouts/exercises/standing_calf_raise.jpg'),
        ],
      ),
    ],
  );
}
