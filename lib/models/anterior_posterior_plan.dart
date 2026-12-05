import 'workout_plan.dart';

/// Anterior / Posterior: front-of-body muscles one day, back-of-body muscles
/// the next, split into upper and lower sessions.
class AnteriorPosteriorPlan {
  AnteriorPosteriorPlan._();

  static const String splitId = 'anterior_posterior';

  static const WorkoutPlan plan = WorkoutPlan(
    splitId: splitId,
    titleEn: 'Anterior / Posterior',
    titleAr: 'Anterior / Posterior',
    heroImage: 'assets/workouts/anterior_posterior.jpg',
    levelEn: 'Intermediate',
    levelAr: 'متوسط',
    focusLabelEn: 'Front & Back',
    focusLabelAr: 'أمامي وخلفي',
    taglineEn: 'Front-of-body and back-of-body days, upper and lower',
    taglineAr: 'أيام للجزء الأمامي وأيام للجزء الخلفي، علوي وسفلي',
    descriptionEn:
        'Splits the body into the muscles you see in the mirror and the ones '
        'you do not. Front days cover chest, front and side delts, triceps and '
        'quadriceps; back days cover the back, rear delts, biceps, hamstrings, '
        'glutes and calves. Each side gets one upper and one lower session.',
    descriptionAr:
        'تقسّم الجسم إلى العضلات التي تراها في المرآة والعضلات التي لا تراها. '
        'أيام الجزء الأمامي تشمل الصدر والكتف الأمامي والجانبي والترايسبس '
        'والفخذ الأمامي، وأيام الجزء الخلفي تشمل الظهر والكتف الخلفي والبايسبس '
        'والفخذ الخلفي والأرداف والسمانة. كل جزء له جلسة علوية وجلسة سفلية.',
    scheduleNoteEn:
        'Four training days and three rest days. Every muscle group is trained '
        'once a week, which leaves plenty of room for recovery.',
    scheduleNoteAr:
        'أربعة أيام تدريب وثلاثة أيام راحة. كل مجموعة عضلية تتدرب مرة واحدة '
        'أسبوعيًا، وهذا يترك مساحة كافية للاستشفاء.',
    days: <WorkoutPlanDay>[
      WorkoutPlanDay(
        id: 'sat_upper_anterior',
        dayNumber: 1,
        dayEn: 'Saturday', dayAr: 'السبت',
        titleEn: 'Upper Anterior', titleAr: 'الجزء العلوي الأمامي',
        focusEn: 'Chest, Front Delts & Triceps', focusAr: 'الصدر والكتف الأمامي والترايسبس', isRestDay: false,
        exercises: <WorkoutPlanExercise>[
          WorkoutPlanExercise(id: 'ap_bench_press', nameEn: 'Barbell Bench Press', nameAr: 'ضغط صدر بالبار على مقعد مستوٍ', muscleEn: 'Chest', muscleAr: 'الصدر', equipmentEn: 'Barbell + Bench', equipmentAr: 'بار + مقعد', sets: 4, reps: '6–10', restSeconds: 120, imageAsset: 'assets/workouts/exercises/barbell_bench_press.jpg'),
          WorkoutPlanExercise(id: 'ap_incline_press', nameEn: 'Incline Dumbbell Press', nameAr: 'ضغط دمبل على مقعد مائل', muscleEn: 'Upper Chest', muscleAr: 'الصدر العلوي', equipmentEn: 'Dumbbells + Incline Bench', equipmentAr: 'دمبل + مقعد مائل', sets: 3, reps: '8–12', restSeconds: 90, imageAsset: 'assets/workouts/exercises/incline_dumbbell_press.jpg'),
          WorkoutPlanExercise(id: 'ap_shoulder_press', nameEn: 'Seated Dumbbell Shoulder Press', nameAr: 'ضغط كتف بالدمبل أثناء الجلوس', muscleEn: 'Front & Side Delts', muscleAr: 'الكتف الأمامي والجانبي', equipmentEn: 'Dumbbells + Bench', equipmentAr: 'دمبل + مقعد', sets: 3, reps: '8–10', restSeconds: 120, imageAsset: 'assets/workouts/exercises/seated_dumbbell_shoulder_press.jpg'),
          WorkoutPlanExercise(id: 'ap_lateral_raise', nameEn: 'Dumbbell Lateral Raise', nameAr: 'رفرفة جانبية بالدمبل', muscleEn: 'Side Delts', muscleAr: 'الكتف الجانبي', equipmentEn: 'Dumbbells', equipmentAr: 'دمبل', sets: 3, reps: '12–15', restSeconds: 60, imageAsset: 'assets/workouts/exercises/dumbbell_lateral_raise.jpg'),
          WorkoutPlanExercise(id: 'ap_cable_fly', nameEn: 'Cable Chest Fly', nameAr: 'تفتيح صدر بالكابل', muscleEn: 'Chest', muscleAr: 'الصدر', equipmentEn: 'Cable Machine', equipmentAr: 'جهاز كابل', sets: 2, reps: '12–15', restSeconds: 60, imageAsset: 'assets/workouts/exercises/cable_chest_fly.jpg'),
          WorkoutPlanExercise(id: 'ap_rope_pushdown', nameEn: 'Rope Triceps Pushdown', nameAr: 'دفع الحبل للترايسبس لأسفل', muscleEn: 'Triceps', muscleAr: 'الترايسبس', equipmentEn: 'Cable + Rope', equipmentAr: 'كابل + حبل', sets: 3, reps: '10–12', restSeconds: 75, imageAsset: 'assets/workouts/exercises/rope_triceps_pushdown.jpg'),
        ],
      ),
      WorkoutPlanDay(
        id: 'sun_lower_posterior',
        dayNumber: 2,
        dayEn: 'Sunday', dayAr: 'الأحد',
        titleEn: 'Lower Posterior', titleAr: 'الجزء السفلي الخلفي',
        focusEn: 'Hamstrings, Glutes & Calves', focusAr: 'الفخذ الخلفي والأرداف والسمانة', isRestDay: false,
        exercises: <WorkoutPlanExercise>[
          WorkoutPlanExercise(id: 'ap_romanian_deadlift', nameEn: 'Romanian Deadlift', nameAr: 'رفعة رومانية', muscleEn: 'Hamstrings + Glutes', muscleAr: 'الفخذ الخلفي والأرداف', equipmentEn: 'Barbell', equipmentAr: 'بار', sets: 4, reps: '8–10', restSeconds: 120, imageAsset: 'assets/workouts/exercises/romanian_deadlift.jpg'),
          WorkoutPlanExercise(id: 'ap_leg_press', nameEn: 'Leg Press', nameAr: 'ضغط الأرجل بالجهاز', muscleEn: 'Quadriceps + Glutes', muscleAr: 'الفخذ الأمامي والأرداف', equipmentEn: 'Leg Press Machine', equipmentAr: 'جهاز ضغط الأرجل', sets: 3, reps: '10–12', restSeconds: 120, imageAsset: 'assets/workouts/exercises/leg_press.jpg'),
          WorkoutPlanExercise(id: 'ap_leg_curl', nameEn: 'Seated Leg Curl', nameAr: 'ثني الأرجل أثناء الجلوس', muscleEn: 'Hamstrings', muscleAr: 'الفخذ الخلفي', equipmentEn: 'Seated Leg Curl Machine', equipmentAr: 'جهاز ثني الأرجل أثناء الجلوس', sets: 4, reps: '10–12', restSeconds: 75, imageAsset: 'assets/workouts/exercises/seated_leg_curl.jpg'),
          WorkoutPlanExercise(id: 'ap_calf_raise', nameEn: 'Standing Calf Raise', nameAr: 'رفع السمانة أثناء الوقوف', muscleEn: 'Calves', muscleAr: 'السمانة', equipmentEn: 'Calf Raise Machine', equipmentAr: 'جهاز السمانة', sets: 4, reps: '12–15', restSeconds: 60, imageAsset: 'assets/workouts/exercises/standing_calf_raise.jpg'),
        ],
      ),
      WorkoutPlanDay(
        id: 'mon_rest',
        dayNumber: 3,
        dayEn: 'Monday', dayAr: 'الاثنين',
        titleEn: 'Rest Day', titleAr: 'يوم راحة',
        focusEn: 'Recovery', focusAr: 'استشفاء', isRestDay: true,
      ),
      WorkoutPlanDay(
        id: 'tue_upper_posterior',
        dayNumber: 4,
        dayEn: 'Tuesday', dayAr: 'الثلاثاء',
        titleEn: 'Upper Posterior', titleAr: 'الجزء العلوي الخلفي',
        focusEn: 'Back, Rear Delts & Biceps', focusAr: 'الظهر والكتف الخلفي والبايسبس', isRestDay: false,
        exercises: <WorkoutPlanExercise>[
          WorkoutPlanExercise(id: 'ap_pullup', nameEn: 'Pull-Up', nameAr: 'العقلة', muscleEn: 'Latissimus Dorsi', muscleAr: 'العضلة الظهرية العريضة', equipmentEn: 'Pull-Up Bar', equipmentAr: 'بار عقلة', sets: 4, reps: '6–10', restSeconds: 120, imageAsset: 'assets/workouts/exercises/pullup_back.jpg'),
          WorkoutPlanExercise(id: 'ap_cable_row', nameEn: 'Cable Row', nameAr: 'تجديف بالكابل', muscleEn: 'Mid Back', muscleAr: 'منتصف الظهر', equipmentEn: 'Cable Machine', equipmentAr: 'جهاز كابل', sets: 3, reps: '8–12', restSeconds: 90, imageAsset: 'assets/workouts/exercises/cable_row.jpg'),
          WorkoutPlanExercise(id: 'ap_lat_pulldown', nameEn: 'Lat Pulldown', nameAr: 'سحب علوي للظهر', muscleEn: 'Latissimus Dorsi', muscleAr: 'العضلة الظهرية العريضة', equipmentEn: 'Lat Pulldown Machine', equipmentAr: 'جهاز السحب العلوي', sets: 3, reps: '10–12', restSeconds: 75, imageAsset: 'assets/workouts/exercises/lat_pulldown.jpg'),
          WorkoutPlanExercise(id: 'ap_reverse_pec_deck', nameEn: 'Reverse Pec Deck', nameAr: 'رفرفة خلفية على جهاز الفراشة', muscleEn: 'Rear Delts', muscleAr: 'الكتف الخلفي', equipmentEn: 'Reverse Pec Deck Machine', equipmentAr: 'جهاز الفراشة العكسية', sets: 3, reps: '12–15', restSeconds: 60, imageAsset: 'assets/workouts/exercises/reverse_pec_deck.jpg'),
          WorkoutPlanExercise(id: 'ap_face_pull', nameEn: 'Face Pull', nameAr: 'سحب الكابل للوجه', muscleEn: 'Rear Delts + Upper Back', muscleAr: 'الكتف الخلفي وأعلى الظهر', equipmentEn: 'Cable + Rope', equipmentAr: 'كابل + حبل', sets: 2, reps: '12–15', restSeconds: 60, imageAsset: 'assets/workouts/exercises/face_pull.jpg'),
          WorkoutPlanExercise(id: 'ap_ez_bar_curl', nameEn: 'EZ Bar Curl', nameAr: 'ثني الذراع ببار EZ', muscleEn: 'Biceps', muscleAr: 'البايسبس', equipmentEn: 'EZ Bar', equipmentAr: 'بار EZ', sets: 3, reps: '8–12', restSeconds: 75, imageAsset: 'assets/workouts/exercises/ez_bar_curl.jpg'),
          WorkoutPlanExercise(id: 'ap_incline_curl', nameEn: 'Incline Dumbbell Curl', nameAr: 'ثني الذراع بالدمبل على مقعد مائل', muscleEn: 'Biceps', muscleAr: 'البايسبس', equipmentEn: 'Dumbbells + Incline Bench', equipmentAr: 'دمبل + مقعد مائل', sets: 2, reps: '10–12', restSeconds: 60, imageAsset: 'assets/workouts/exercises/incline_dumbbell_curl.jpg'),
        ],
      ),
      WorkoutPlanDay(
        id: 'wed_lower_anterior',
        dayNumber: 5,
        dayEn: 'Wednesday', dayAr: 'الأربعاء',
        titleEn: 'Lower Anterior', titleAr: 'الجزء السفلي الأمامي',
        focusEn: 'Quadriceps & Calves', focusAr: 'الفخذ الأمامي والسمانة', isRestDay: false,
        exercises: <WorkoutPlanExercise>[
          WorkoutPlanExercise(id: 'ap_back_squat', nameEn: 'Barbell Back Squat', nameAr: 'سكوات بالبار على الظهر', muscleEn: 'Quadriceps + Glutes', muscleAr: 'الفخذ الأمامي والأرداف', equipmentEn: 'Barbell + Squat Rack', equipmentAr: 'بار + حامل سكوات', sets: 4, reps: '6–10', restSeconds: 150, imageAsset: 'assets/workouts/exercises/barbell_back_squat.jpg'),
          WorkoutPlanExercise(id: 'ap_leg_press_b', nameEn: 'Leg Press', nameAr: 'ضغط الأرجل بالجهاز', muscleEn: 'Quadriceps', muscleAr: 'الفخذ الأمامي', equipmentEn: 'Leg Press Machine', equipmentAr: 'جهاز ضغط الأرجل', sets: 4, reps: '10–12', restSeconds: 120, imageAsset: 'assets/workouts/exercises/leg_press.jpg'),
          WorkoutPlanExercise(id: 'ap_leg_curl_b', nameEn: 'Seated Leg Curl', nameAr: 'ثني الأرجل أثناء الجلوس', muscleEn: 'Hamstrings', muscleAr: 'الفخذ الخلفي', equipmentEn: 'Seated Leg Curl Machine', equipmentAr: 'جهاز ثني الأرجل أثناء الجلوس', sets: 2, reps: '10–12', restSeconds: 75, imageAsset: 'assets/workouts/exercises/seated_leg_curl.jpg'),
          WorkoutPlanExercise(id: 'ap_calf_raise_b', nameEn: 'Standing Calf Raise', nameAr: 'رفع السمانة أثناء الوقوف', muscleEn: 'Calves', muscleAr: 'السمانة', equipmentEn: 'Calf Raise Machine', equipmentAr: 'جهاز السمانة', sets: 5, reps: '12–15', restSeconds: 60, imageAsset: 'assets/workouts/exercises/standing_calf_raise.jpg'),
        ],
      ),
      WorkoutPlanDay(
        id: 'thu_rest',
        dayNumber: 6,
        dayEn: 'Thursday', dayAr: 'الخميس',
        titleEn: 'Rest Day', titleAr: 'يوم راحة',
        focusEn: 'Recovery', focusAr: 'استشفاء', isRestDay: true,
      ),
      WorkoutPlanDay(
        id: 'fri_rest',
        dayNumber: 7,
        dayEn: 'Friday', dayAr: 'الجمعة',
        titleEn: 'Rest Day', titleAr: 'يوم راحة',
        focusEn: 'Recovery', focusAr: 'استشفاء', isRestDay: true,
      ),
    ],
  );
}
