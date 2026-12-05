import 'workout_plan.dart';

/// Arnold Split: chest and back together, then shoulders and arms, then legs,
/// repeated twice a week — the high-volume style of the golden era.
class ArnoldSplitPlan {
  ArnoldSplitPlan._();

  static const String splitId = 'arnold_split';

  static const WorkoutPlan plan = WorkoutPlan(
    splitId: splitId,
    titleEn: 'Arnold Split',
    titleAr: 'Arnold Split',
    heroImage: 'assets/workouts/arnold_split.jpg',
    levelEn: 'Advanced',
    levelAr: 'متقدم',
    focusLabelEn: 'Muscle Pairs',
    focusLabelAr: 'عضلات مزدوجة',
    taglineEn: 'Chest and back, shoulders and arms, legs — twice a week',
    taglineAr: 'صدر وظهر، كتف وذراع، أرجل — مرتين أسبوعيًا',
    descriptionEn:
        'A classic high-volume split that pairs two muscle groups per session: '
        'chest with back, shoulders with arms, then legs. The three sessions '
        'repeat twice a week, so every muscle is trained every four to five days.',
    descriptionAr:
        'تقسيمة كلاسيكية بحجم تدريب عالٍ، تجمع مجموعتين عضليتين في الجلسة: '
        'الصدر مع الظهر، الكتف مع الذراع، ثم الأرجل. الجلسات الثلاث تتكرر مرتين '
        'أسبوعيًا، فكل عضلة تتدرب كل أربعة إلى خمسة أيام.',
    scheduleNoteEn:
        'Six training days and one rest day. Volume is high, so choose it only '
        'if you already train consistently and recover well.',
    scheduleNoteAr:
        'ستة أيام تدريب ويوم راحة واحد. حجم التدريب عالٍ، فاخترها فقط إذا كنت '
        'تتمرن بانتظام وتستشفى بشكل جيد.',
    days: <WorkoutPlanDay>[
      WorkoutPlanDay(
        id: 'sat_chest_back_a',
        dayNumber: 1,
        dayEn: 'Saturday', dayAr: 'السبت',
        titleEn: 'Chest & Back', titleAr: 'الصدر والظهر',
        focusEn: 'Chest & Back', focusAr: 'الصدر والظهر', isRestDay: false,
        exercises: <WorkoutPlanExercise>[
          WorkoutPlanExercise(id: 'arnold_bench_press', nameEn: 'Barbell Bench Press', nameAr: 'ضغط صدر بالبار على مقعد مستوٍ', muscleEn: 'Chest', muscleAr: 'الصدر', equipmentEn: 'Barbell + Bench', equipmentAr: 'بار + مقعد', sets: 4, reps: '6–10', restSeconds: 120, imageAsset: 'assets/workouts/exercises/barbell_bench_press.jpg'),
          WorkoutPlanExercise(id: 'arnold_incline_dumbbell_press', nameEn: 'Incline Dumbbell Press', nameAr: 'ضغط دمبل على مقعد مائل', muscleEn: 'Upper Chest', muscleAr: 'الصدر العلوي', equipmentEn: 'Dumbbells + Incline Bench', equipmentAr: 'دمبل + مقعد مائل', sets: 3, reps: '8–12', restSeconds: 90, imageAsset: 'assets/workouts/exercises/incline_dumbbell_press.jpg'),
          WorkoutPlanExercise(id: 'arnold_cable_fly', nameEn: 'Cable Chest Fly', nameAr: 'تفتيح صدر بالكابل', muscleEn: 'Chest', muscleAr: 'الصدر', equipmentEn: 'Cable Machine', equipmentAr: 'جهاز كابل', sets: 3, reps: '12–15', restSeconds: 60, imageAsset: 'assets/workouts/exercises/cable_chest_fly.jpg'),
          WorkoutPlanExercise(id: 'arnold_pullup', nameEn: 'Pull-Up', nameAr: 'العقلة', muscleEn: 'Latissimus Dorsi', muscleAr: 'العضلة الظهرية العريضة', equipmentEn: 'Pull-Up Bar', equipmentAr: 'بار عقلة', sets: 4, reps: '6–10', restSeconds: 120, imageAsset: 'assets/workouts/exercises/pullup_back.jpg'),
          WorkoutPlanExercise(id: 'arnold_cable_row', nameEn: 'Cable Row', nameAr: 'تجديف بالكابل', muscleEn: 'Mid Back', muscleAr: 'منتصف الظهر', equipmentEn: 'Cable Machine', equipmentAr: 'جهاز كابل', sets: 3, reps: '8–12', restSeconds: 90, imageAsset: 'assets/workouts/exercises/cable_row.jpg'),
          WorkoutPlanExercise(id: 'arnold_lat_pulldown', nameEn: 'Lat Pulldown', nameAr: 'سحب علوي للظهر', muscleEn: 'Latissimus Dorsi', muscleAr: 'العضلة الظهرية العريضة', equipmentEn: 'Lat Pulldown Machine', equipmentAr: 'جهاز السحب العلوي', sets: 3, reps: '10–12', restSeconds: 75, imageAsset: 'assets/workouts/exercises/lat_pulldown.jpg'),
        ],
      ),
      WorkoutPlanDay(
        id: 'sun_shoulders_arms_a',
        dayNumber: 2,
        dayEn: 'Sunday', dayAr: 'الأحد',
        titleEn: 'Shoulders & Arms', titleAr: 'الكتف والذراع',
        focusEn: 'Shoulders, Biceps & Triceps', focusAr: 'الأكتاف والبايسبس والترايسبس', isRestDay: false,
        exercises: <WorkoutPlanExercise>[
          WorkoutPlanExercise(id: 'arnold_shoulder_press', nameEn: 'Seated Dumbbell Shoulder Press', nameAr: 'ضغط كتف بالدمبل أثناء الجلوس', muscleEn: 'Front & Side Delts', muscleAr: 'الكتف الأمامي والجانبي', equipmentEn: 'Dumbbells + Bench', equipmentAr: 'دمبل + مقعد', sets: 4, reps: '8–10', restSeconds: 120, imageAsset: 'assets/workouts/exercises/seated_dumbbell_shoulder_press.jpg'),
          WorkoutPlanExercise(id: 'arnold_lateral_raise', nameEn: 'Dumbbell Lateral Raise', nameAr: 'رفرفة جانبية بالدمبل', muscleEn: 'Side Delts', muscleAr: 'الكتف الجانبي', equipmentEn: 'Dumbbells', equipmentAr: 'دمبل', sets: 4, reps: '12–15', restSeconds: 60, imageAsset: 'assets/workouts/exercises/dumbbell_lateral_raise.jpg'),
          WorkoutPlanExercise(id: 'arnold_reverse_pec_deck', nameEn: 'Reverse Pec Deck', nameAr: 'رفرفة خلفية على جهاز الفراشة', muscleEn: 'Rear Delts', muscleAr: 'الكتف الخلفي', equipmentEn: 'Reverse Pec Deck Machine', equipmentAr: 'جهاز الفراشة العكسية', sets: 3, reps: '12–15', restSeconds: 60, imageAsset: 'assets/workouts/exercises/reverse_pec_deck.jpg'),
          WorkoutPlanExercise(id: 'arnold_ez_bar_curl', nameEn: 'EZ Bar Curl', nameAr: 'ثني الذراع ببار EZ', muscleEn: 'Biceps', muscleAr: 'البايسبس', equipmentEn: 'EZ Bar', equipmentAr: 'بار EZ', sets: 3, reps: '8–12', restSeconds: 75, imageAsset: 'assets/workouts/exercises/ez_bar_curl.jpg'),
          WorkoutPlanExercise(id: 'arnold_incline_curl', nameEn: 'Incline Dumbbell Curl', nameAr: 'ثني الذراع بالدمبل على مقعد مائل', muscleEn: 'Biceps', muscleAr: 'البايسبس', equipmentEn: 'Dumbbells + Incline Bench', equipmentAr: 'دمبل + مقعد مائل', sets: 3, reps: '10–12', restSeconds: 60, imageAsset: 'assets/workouts/exercises/incline_dumbbell_curl.jpg'),
          WorkoutPlanExercise(id: 'arnold_rope_pushdown', nameEn: 'Rope Triceps Pushdown', nameAr: 'دفع الحبل للترايسبس لأسفل', muscleEn: 'Triceps', muscleAr: 'الترايسبس', equipmentEn: 'Cable + Rope', equipmentAr: 'كابل + حبل', sets: 3, reps: '10–12', restSeconds: 75, imageAsset: 'assets/workouts/exercises/rope_triceps_pushdown.jpg'),
          WorkoutPlanExercise(id: 'arnold_overhead_extension', nameEn: 'Overhead Cable Triceps Extension', nameAr: 'مد الترايسبس بالكابل فوق الرأس', muscleEn: 'Triceps', muscleAr: 'الترايسبس', equipmentEn: 'Cable + Rope', equipmentAr: 'كابل + حبل', sets: 3, reps: '10–12', restSeconds: 60, imageAsset: 'assets/workouts/exercises/overhead_cable_triceps_extension.jpg'),
        ],
      ),
      WorkoutPlanDay(
        id: 'mon_legs_a',
        dayNumber: 3,
        dayEn: 'Monday', dayAr: 'الاثنين',
        titleEn: 'Legs Day', titleAr: 'تمارين الأرجل',
        focusEn: 'Quadriceps, Hamstrings & Glutes', focusAr: 'الفخذ الأمامي والخلفي والأرداف', isRestDay: false,
        exercises: <WorkoutPlanExercise>[
          WorkoutPlanExercise(id: 'arnold_back_squat', nameEn: 'Barbell Back Squat', nameAr: 'سكوات بالبار على الظهر', muscleEn: 'Quadriceps + Glutes', muscleAr: 'الفخذ الأمامي والأرداف', equipmentEn: 'Barbell + Squat Rack', equipmentAr: 'بار + حامل سكوات', sets: 4, reps: '6–10', restSeconds: 150, imageAsset: 'assets/workouts/exercises/barbell_back_squat.jpg'),
          WorkoutPlanExercise(id: 'arnold_leg_press', nameEn: 'Leg Press', nameAr: 'ضغط الأرجل بالجهاز', muscleEn: 'Quadriceps', muscleAr: 'الفخذ الأمامي', equipmentEn: 'Leg Press Machine', equipmentAr: 'جهاز ضغط الأرجل', sets: 3, reps: '10–12', restSeconds: 120, imageAsset: 'assets/workouts/exercises/leg_press.jpg'),
          WorkoutPlanExercise(id: 'arnold_romanian_deadlift', nameEn: 'Romanian Deadlift', nameAr: 'رفعة رومانية', muscleEn: 'Hamstrings + Glutes', muscleAr: 'الفخذ الخلفي والأرداف', equipmentEn: 'Barbell', equipmentAr: 'بار', sets: 3, reps: '8–10', restSeconds: 120, imageAsset: 'assets/workouts/exercises/romanian_deadlift.jpg'),
          WorkoutPlanExercise(id: 'arnold_leg_curl', nameEn: 'Seated Leg Curl', nameAr: 'ثني الأرجل أثناء الجلوس', muscleEn: 'Hamstrings', muscleAr: 'الفخذ الخلفي', equipmentEn: 'Seated Leg Curl Machine', equipmentAr: 'جهاز ثني الأرجل أثناء الجلوس', sets: 3, reps: '10–12', restSeconds: 75, imageAsset: 'assets/workouts/exercises/seated_leg_curl.jpg'),
          WorkoutPlanExercise(id: 'arnold_calf_raise', nameEn: 'Standing Calf Raise', nameAr: 'رفع السمانة أثناء الوقوف', muscleEn: 'Calves', muscleAr: 'السمانة', equipmentEn: 'Calf Raise Machine', equipmentAr: 'جهاز السمانة', sets: 4, reps: '12–15', restSeconds: 60, imageAsset: 'assets/workouts/exercises/standing_calf_raise.jpg'),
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
        id: 'wed_chest_back_b',
        dayNumber: 5,
        dayEn: 'Wednesday', dayAr: 'الأربعاء',
        titleEn: 'Chest & Back B', titleAr: 'الصدر والظهر ب',
        focusEn: 'Chest & Back', focusAr: 'الصدر والظهر', isRestDay: false,
        exercises: <WorkoutPlanExercise>[
          WorkoutPlanExercise(id: 'arnold_incline_press', nameEn: 'Incline Dumbbell Press', nameAr: 'ضغط دمبل على مقعد مائل', muscleEn: 'Upper Chest', muscleAr: 'الصدر العلوي', equipmentEn: 'Dumbbells + Incline Bench', equipmentAr: 'دمبل + مقعد مائل', sets: 4, reps: '8–12', restSeconds: 90, imageAsset: 'assets/workouts/exercises/incline_press.jpg'),
          WorkoutPlanExercise(id: 'arnold_machine_chest_press', nameEn: 'Machine Chest Press', nameAr: 'ضغط الصدر بالجهاز', muscleEn: 'Chest', muscleAr: 'الصدر', equipmentEn: 'Chest Press Machine', equipmentAr: 'جهاز ضغط الصدر', sets: 3, reps: '10–12', restSeconds: 90, imageAsset: 'assets/workouts/exercises/machine_chest_press.jpg'),
          WorkoutPlanExercise(id: 'arnold_cable_fly_b', nameEn: 'Cable Chest Fly', nameAr: 'تفتيح صدر بالكابل', muscleEn: 'Chest', muscleAr: 'الصدر', equipmentEn: 'Cable Machine', equipmentAr: 'جهاز كابل', sets: 3, reps: '12–15', restSeconds: 60, imageAsset: 'assets/workouts/exercises/cable_chest_fly.jpg'),
          WorkoutPlanExercise(id: 'arnold_supported_row', nameEn: 'Chest-Supported Row', nameAr: 'تجديف مع دعم الصدر', muscleEn: 'Mid Back', muscleAr: 'منتصف الظهر', equipmentEn: 'Chest-Supported Row Machine', equipmentAr: 'جهاز تجديف بدعم الصدر', sets: 4, reps: '8–12', restSeconds: 90, imageAsset: 'assets/workouts/exercises/chest_supported_row.jpg'),
          WorkoutPlanExercise(id: 'arnold_seated_cable_row', nameEn: 'Seated Cable Row', nameAr: 'تجديف بالكابل أثناء الجلوس', muscleEn: 'Mid Back', muscleAr: 'منتصف الظهر', equipmentEn: 'Cable Machine', equipmentAr: 'جهاز كابل', sets: 3, reps: '10–12', restSeconds: 75, imageAsset: 'assets/workouts/exercises/seated_cable_row.jpg'),
          WorkoutPlanExercise(id: 'arnold_straight_arm_pulldown', nameEn: 'Straight-Arm Pulldown', nameAr: 'سحب الكابل بذراعين مفرودتين', muscleEn: 'Latissimus Dorsi', muscleAr: 'العضلة الظهرية العريضة', equipmentEn: 'Cable + Straight Bar', equipmentAr: 'كابل + بار مستقيم', sets: 3, reps: '12–15', restSeconds: 60, imageAsset: 'assets/workouts/exercises/straight_arm_pulldown.jpg'),
        ],
      ),
      WorkoutPlanDay(
        id: 'thu_shoulders_arms_b',
        dayNumber: 6,
        dayEn: 'Thursday', dayAr: 'الخميس',
        titleEn: 'Shoulders & Arms B', titleAr: 'الكتف والذراع ب',
        focusEn: 'Shoulders, Biceps & Triceps', focusAr: 'الأكتاف والبايسبس والترايسبس', isRestDay: false,
        exercises: <WorkoutPlanExercise>[
          WorkoutPlanExercise(id: 'arnold_shoulder_press_b', nameEn: 'Seated Dumbbell Shoulder Press', nameAr: 'ضغط كتف بالدمبل أثناء الجلوس', muscleEn: 'Front & Side Delts', muscleAr: 'الكتف الأمامي والجانبي', equipmentEn: 'Dumbbells + Bench', equipmentAr: 'دمبل + مقعد', sets: 4, reps: '8–10', restSeconds: 120, imageAsset: 'assets/workouts/exercises/seated_dumbbell_shoulder_press.jpg'),
          WorkoutPlanExercise(id: 'arnold_lateral_raise_b', nameEn: 'Dumbbell Lateral Raise', nameAr: 'رفرفة جانبية بالدمبل', muscleEn: 'Side Delts', muscleAr: 'الكتف الجانبي', equipmentEn: 'Dumbbells', equipmentAr: 'دمبل', sets: 4, reps: '12–15', restSeconds: 60, imageAsset: 'assets/workouts/exercises/dumbbell_lateral_raise.jpg'),
          WorkoutPlanExercise(id: 'arnold_face_pull', nameEn: 'Face Pull', nameAr: 'سحب الكابل للوجه', muscleEn: 'Rear Delts + Upper Back', muscleAr: 'الكتف الخلفي وأعلى الظهر', equipmentEn: 'Cable + Rope', equipmentAr: 'كابل + حبل', sets: 3, reps: '12–15', restSeconds: 60, imageAsset: 'assets/workouts/exercises/face_pull.jpg'),
          WorkoutPlanExercise(id: 'arnold_hammer_curl', nameEn: 'Hammer Curl', nameAr: 'هامر كيرل', muscleEn: 'Biceps + Brachialis', muscleAr: 'البايسبس والعضلة العضدية', equipmentEn: 'Dumbbells', equipmentAr: 'دمبل', sets: 3, reps: '10–12', restSeconds: 60, imageAsset: 'assets/workouts/exercises/hammer_curl.jpg'),
          WorkoutPlanExercise(id: 'arnold_ez_bar_curl_b', nameEn: 'EZ Bar Curl', nameAr: 'ثني الذراع ببار EZ', muscleEn: 'Biceps', muscleAr: 'البايسبس', equipmentEn: 'EZ Bar', equipmentAr: 'بار EZ', sets: 3, reps: '10–12', restSeconds: 60, imageAsset: 'assets/workouts/exercises/ez_bar_curl.jpg'),
          WorkoutPlanExercise(id: 'arnold_rope_pushdown_b', nameEn: 'Rope Triceps Pushdown', nameAr: 'دفع الحبل للترايسبس لأسفل', muscleEn: 'Triceps', muscleAr: 'الترايسبس', equipmentEn: 'Cable + Rope', equipmentAr: 'كابل + حبل', sets: 3, reps: '12–15', restSeconds: 60, imageAsset: 'assets/workouts/exercises/rope_triceps_pushdown.jpg'),
          WorkoutPlanExercise(id: 'arnold_overhead_extension_b', nameEn: 'Overhead Cable Triceps Extension', nameAr: 'مد الترايسبس بالكابل فوق الرأس', muscleEn: 'Triceps', muscleAr: 'الترايسبس', equipmentEn: 'Cable + Rope', equipmentAr: 'كابل + حبل', sets: 3, reps: '12–15', restSeconds: 60, imageAsset: 'assets/workouts/exercises/overhead_cable_triceps_extension.jpg'),
        ],
      ),
      WorkoutPlanDay(
        id: 'fri_legs_b',
        dayNumber: 7,
        dayEn: 'Friday', dayAr: 'الجمعة',
        titleEn: 'Legs Day B', titleAr: 'تمارين الأرجل ب',
        focusEn: 'Hamstrings, Glutes & Calves', focusAr: 'الفخذ الخلفي والأرداف والسمانة', isRestDay: false,
        exercises: <WorkoutPlanExercise>[
          WorkoutPlanExercise(id: 'arnold_romanian_deadlift_b', nameEn: 'Romanian Deadlift', nameAr: 'رفعة رومانية', muscleEn: 'Hamstrings + Glutes', muscleAr: 'الفخذ الخلفي والأرداف', equipmentEn: 'Barbell', equipmentAr: 'بار', sets: 4, reps: '8–10', restSeconds: 120, imageAsset: 'assets/workouts/exercises/romanian_deadlift.jpg'),
          WorkoutPlanExercise(id: 'arnold_leg_press_b', nameEn: 'Leg Press', nameAr: 'ضغط الأرجل بالجهاز', muscleEn: 'Quadriceps', muscleAr: 'الفخذ الأمامي', equipmentEn: 'Leg Press Machine', equipmentAr: 'جهاز ضغط الأرجل', sets: 4, reps: '10–15', restSeconds: 120, imageAsset: 'assets/workouts/exercises/leg_press.jpg'),
          WorkoutPlanExercise(id: 'arnold_leg_curl_b', nameEn: 'Seated Leg Curl', nameAr: 'ثني الأرجل أثناء الجلوس', muscleEn: 'Hamstrings', muscleAr: 'الفخذ الخلفي', equipmentEn: 'Seated Leg Curl Machine', equipmentAr: 'جهاز ثني الأرجل أثناء الجلوس', sets: 4, reps: '10–12', restSeconds: 75, imageAsset: 'assets/workouts/exercises/seated_leg_curl.jpg'),
          WorkoutPlanExercise(id: 'arnold_calf_raise_b', nameEn: 'Standing Calf Raise', nameAr: 'رفع السمانة أثناء الوقوف', muscleEn: 'Calves', muscleAr: 'السمانة', equipmentEn: 'Calf Raise Machine', equipmentAr: 'جهاز السمانة', sets: 4, reps: '15–20', restSeconds: 60, imageAsset: 'assets/workouts/exercises/standing_calf_raise.jpg'),
        ],
      ),
    ],
  );
}
