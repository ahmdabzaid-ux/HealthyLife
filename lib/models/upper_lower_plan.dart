import 'workout_plan.dart';

/// Upper / Lower: one upper-body day and one lower-body day, each trained
/// twice a week.
class UpperLowerPlan {
  UpperLowerPlan._();

  static const String splitId = 'upper_lower';

  static const WorkoutPlan plan = WorkoutPlan(
    splitId: splitId,
    titleEn: 'Upper / Lower',
    titleAr: 'Upper / Lower',
    heroImage: 'assets/workouts/upper_lower.jpg',
    levelEn: 'Beginner',
    levelAr: 'مبتدئ',
    focusLabelEn: 'Upper & Lower',
    focusLabelAr: 'علوي وسفلي',
    taglineEn: 'Upper-body and lower-body days, each twice a week',
    taglineAr: 'أيام للجزء العلوي وأيام للجزء السفلي، كل منهما مرتين أسبوعيًا',
    descriptionEn:
        'The simplest way to train every muscle twice a week: one day for the '
        'whole upper body and one for the whole lower body, repeated with a '
        'rest day between. The first pair of days is heavier and lower in reps, '
        'the second pair adds volume and reps.',
    descriptionAr:
        'أبسط طريقة لتدريب كل عضلة مرتين أسبوعيًا: يوم للجزء العلوي كله ويوم '
        'للجزء السفلي كله، ويتكرران مع يوم راحة بينهما. أول زوج أيام بأوزان '
        'أثقل وتكرارات أقل، والزوج الثاني بزيادة في حجم التدريب والتكرارات.',
    scheduleNoteEn:
        'Four training days and three rest days. Every muscle group is trained '
        'twice a week, which makes it a good starting point for a new lifter.',
    scheduleNoteAr:
        'أربعة أيام تدريب وثلاثة أيام راحة. كل مجموعة عضلية تتدرب مرتين '
        'أسبوعيًا، وده يخليها نقطة بداية مناسبة للمبتدئ.',
    days: <WorkoutPlanDay>[
      WorkoutPlanDay(
        id: 'sat_upper_a',
        dayNumber: 1,
        dayEn: 'Saturday', dayAr: 'السبت',
        titleEn: 'Upper Body A', titleAr: 'الجزء العلوي أ',
        focusEn: 'Chest, Back & Shoulders', focusAr: 'الصدر والظهر والكتف', isRestDay: false,
        exercises: <WorkoutPlanExercise>[
          WorkoutPlanExercise(id: 'ul_bench_press', nameEn: 'Barbell Bench Press', nameAr: 'ضغط صدر بالبار على مقعد مستوٍ', muscleEn: 'Chest', muscleAr: 'الصدر', equipmentEn: 'Barbell + Bench', equipmentAr: 'بار + مقعد', sets: 4, reps: '6–8', restSeconds: 120, imageAsset: 'assets/workouts/exercises/barbell_bench_press.jpg'),
          WorkoutPlanExercise(id: 'ul_cable_row', nameEn: 'Cable Row', nameAr: 'تجديف بالكابل', muscleEn: 'Mid Back', muscleAr: 'منتصف الظهر', equipmentEn: 'Cable Machine', equipmentAr: 'جهاز كابل', sets: 4, reps: '6–10', restSeconds: 120, imageAsset: 'assets/workouts/exercises/cable_row.jpg'),
          WorkoutPlanExercise(id: 'ul_shoulder_press', nameEn: 'Seated Dumbbell Shoulder Press', nameAr: 'ضغط كتف بالدمبل أثناء الجلوس', muscleEn: 'Front & Side Delts', muscleAr: 'الكتف الأمامي والجانبي', equipmentEn: 'Dumbbells + Bench', equipmentAr: 'دمبل + مقعد', sets: 3, reps: '8–10', restSeconds: 120, imageAsset: 'assets/workouts/exercises/seated_dumbbell_shoulder_press.jpg'),
          WorkoutPlanExercise(id: 'ul_lat_pulldown', nameEn: 'Lat Pulldown', nameAr: 'سحب علوي للظهر', muscleEn: 'Latissimus Dorsi', muscleAr: 'العضلة الظهرية العريضة', equipmentEn: 'Lat Pulldown Machine', equipmentAr: 'جهاز السحب العلوي', sets: 3, reps: '8–12', restSeconds: 75, imageAsset: 'assets/workouts/exercises/lat_pulldown.jpg'),
          WorkoutPlanExercise(id: 'ul_ez_bar_curl', nameEn: 'EZ Bar Curl', nameAr: 'ثني الذراع ببار EZ', muscleEn: 'Biceps', muscleAr: 'البايسبس', equipmentEn: 'EZ Bar', equipmentAr: 'بار EZ', sets: 3, reps: '8–12', restSeconds: 75, imageAsset: 'assets/workouts/exercises/ez_bar_curl.jpg'),
          WorkoutPlanExercise(id: 'ul_rope_pushdown', nameEn: 'Rope Triceps Pushdown', nameAr: 'دفع الحبل للترايسبس لأسفل', muscleEn: 'Triceps', muscleAr: 'الترايسبس', equipmentEn: 'Cable + Rope', equipmentAr: 'كابل + حبل', sets: 3, reps: '10–12', restSeconds: 60, imageAsset: 'assets/workouts/exercises/rope_triceps_pushdown.jpg'),
        ],
      ),
      WorkoutPlanDay(
        id: 'sun_lower_a',
        dayNumber: 2,
        dayEn: 'Sunday', dayAr: 'الأحد',
        titleEn: 'Lower Body A', titleAr: 'الجزء السفلي أ',
        focusEn: 'Quadriceps, Hamstrings & Calves', focusAr: 'الفخذ الأمامي والخلفي والسمانة', isRestDay: false,
        exercises: <WorkoutPlanExercise>[
          WorkoutPlanExercise(id: 'ul_back_squat', nameEn: 'Barbell Back Squat', nameAr: 'سكوات بالبار على الظهر', muscleEn: 'Quadriceps + Glutes', muscleAr: 'الفخذ الأمامي والأرداف', equipmentEn: 'Barbell + Squat Rack', equipmentAr: 'بار + حامل سكوات', sets: 4, reps: '6–8', restSeconds: 150, imageAsset: 'assets/workouts/exercises/barbell_back_squat.jpg'),
          WorkoutPlanExercise(id: 'ul_romanian_deadlift', nameEn: 'Romanian Deadlift', nameAr: 'رفعة رومانية', muscleEn: 'Hamstrings + Glutes', muscleAr: 'الفخذ الخلفي والأرداف', equipmentEn: 'Barbell', equipmentAr: 'بار', sets: 3, reps: '8–10', restSeconds: 120, imageAsset: 'assets/workouts/exercises/romanian_deadlift.jpg'),
          WorkoutPlanExercise(id: 'ul_leg_press', nameEn: 'Leg Press', nameAr: 'ضغط الأرجل بالجهاز', muscleEn: 'Quadriceps', muscleAr: 'الفخذ الأمامي', equipmentEn: 'Leg Press Machine', equipmentAr: 'جهاز ضغط الأرجل', sets: 3, reps: '10–12', restSeconds: 120, imageAsset: 'assets/workouts/exercises/leg_press.jpg'),
          WorkoutPlanExercise(id: 'ul_leg_curl', nameEn: 'Seated Leg Curl', nameAr: 'ثني الأرجل أثناء الجلوس', muscleEn: 'Hamstrings', muscleAr: 'الفخذ الخلفي', equipmentEn: 'Seated Leg Curl Machine', equipmentAr: 'جهاز ثني الأرجل أثناء الجلوس', sets: 3, reps: '10–12', restSeconds: 75, imageAsset: 'assets/workouts/exercises/seated_leg_curl.jpg'),
          WorkoutPlanExercise(id: 'ul_calf_raise', nameEn: 'Standing Calf Raise', nameAr: 'رفع السمانة أثناء الوقوف', muscleEn: 'Calves', muscleAr: 'السمانة', equipmentEn: 'Calf Raise Machine', equipmentAr: 'جهاز السمانة', sets: 4, reps: '12–15', restSeconds: 60, imageAsset: 'assets/workouts/exercises/standing_calf_raise.jpg'),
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
        id: 'tue_upper_b',
        dayNumber: 4,
        dayEn: 'Tuesday', dayAr: 'الثلاثاء',
        titleEn: 'Upper Body B', titleAr: 'الجزء العلوي ب',
        focusEn: 'Chest, Back, Delts & Arms', focusAr: 'الصدر والظهر والكتف والذراع', isRestDay: false,
        exercises: <WorkoutPlanExercise>[
          WorkoutPlanExercise(id: 'ul_incline_press', nameEn: 'Incline Dumbbell Press', nameAr: 'ضغط دمبل على مقعد مائل', muscleEn: 'Upper Chest', muscleAr: 'الصدر العلوي', equipmentEn: 'Dumbbells + Incline Bench', equipmentAr: 'دمبل + مقعد مائل', sets: 4, reps: '8–12', restSeconds: 90, imageAsset: 'assets/workouts/exercises/incline_dumbbell_press.jpg'),
          WorkoutPlanExercise(id: 'ul_supported_row', nameEn: 'Chest-Supported Row', nameAr: 'تجديف مع دعم الصدر', muscleEn: 'Mid Back', muscleAr: 'منتصف الظهر', equipmentEn: 'Chest-Supported Row Machine', equipmentAr: 'جهاز تجديف بدعم الصدر', sets: 4, reps: '8–12', restSeconds: 90, imageAsset: 'assets/workouts/exercises/chest_supported_row.jpg'),
          WorkoutPlanExercise(id: 'ul_machine_chest_press', nameEn: 'Machine Chest Press', nameAr: 'ضغط الصدر بالجهاز', muscleEn: 'Chest', muscleAr: 'الصدر', equipmentEn: 'Chest Press Machine', equipmentAr: 'جهاز ضغط الصدر', sets: 3, reps: '10–12', restSeconds: 90, imageAsset: 'assets/workouts/exercises/machine_chest_press.jpg'),
          WorkoutPlanExercise(id: 'ul_lateral_raise', nameEn: 'Dumbbell Lateral Raise', nameAr: 'رفرفة جانبية بالدمبل', muscleEn: 'Side Delts', muscleAr: 'الكتف الجانبي', equipmentEn: 'Dumbbells', equipmentAr: 'دمبل', sets: 4, reps: '12–15', restSeconds: 60, imageAsset: 'assets/workouts/exercises/dumbbell_lateral_raise.jpg'),
          WorkoutPlanExercise(id: 'ul_hammer_curl', nameEn: 'Hammer Curl', nameAr: 'هامر كيرل', muscleEn: 'Biceps + Brachialis', muscleAr: 'البايسبس والعضلة العضدية', equipmentEn: 'Dumbbells', equipmentAr: 'دمبل', sets: 3, reps: '10–12', restSeconds: 60, imageAsset: 'assets/workouts/exercises/hammer_curl.jpg'),
          WorkoutPlanExercise(id: 'ul_overhead_extension', nameEn: 'Overhead Cable Triceps Extension', nameAr: 'مد الترايسبس بالكابل فوق الرأس', muscleEn: 'Triceps', muscleAr: 'الترايسبس', equipmentEn: 'Cable + Rope', equipmentAr: 'كابل + حبل', sets: 3, reps: '10–12', restSeconds: 60, imageAsset: 'assets/workouts/exercises/overhead_cable_triceps_extension.jpg'),
        ],
      ),
      WorkoutPlanDay(
        id: 'wed_lower_b',
        dayNumber: 5,
        dayEn: 'Wednesday', dayAr: 'الأربعاء',
        titleEn: 'Lower Body B', titleAr: 'الجزء السفلي ب',
        focusEn: 'Glutes, Hamstrings & Calves', focusAr: 'الأرداف والفخذ الخلفي والسمانة', isRestDay: false,
        exercises: <WorkoutPlanExercise>[
          WorkoutPlanExercise(id: 'ul_leg_press_b', nameEn: 'Leg Press', nameAr: 'ضغط الأرجل بالجهاز', muscleEn: 'Quadriceps', muscleAr: 'الفخذ الأمامي', equipmentEn: 'Leg Press Machine', equipmentAr: 'جهاز ضغط الأرجل', sets: 4, reps: '10–15', restSeconds: 120, imageAsset: 'assets/workouts/exercises/leg_press.jpg'),
          WorkoutPlanExercise(id: 'ul_romanian_deadlift_b', nameEn: 'Romanian Deadlift', nameAr: 'رفعة رومانية', muscleEn: 'Hamstrings + Glutes', muscleAr: 'الفخذ الخلفي والأرداف', equipmentEn: 'Barbell', equipmentAr: 'بار', sets: 3, reps: '10–12', restSeconds: 90, imageAsset: 'assets/workouts/exercises/romanian_deadlift.jpg'),
          WorkoutPlanExercise(id: 'ul_leg_curl_b', nameEn: 'Seated Leg Curl', nameAr: 'ثني الأرجل أثناء الجلوس', muscleEn: 'Hamstrings', muscleAr: 'الفخذ الخلفي', equipmentEn: 'Seated Leg Curl Machine', equipmentAr: 'جهاز ثني الأرجل أثناء الجلوس', sets: 4, reps: '12–15', restSeconds: 75, imageAsset: 'assets/workouts/exercises/seated_leg_curl.jpg'),
          WorkoutPlanExercise(id: 'ul_squat_b', nameEn: 'Barbell Squat', nameAr: 'سكوات بالبار', muscleEn: 'Quadriceps + Glutes', muscleAr: 'الفخذ الأمامي والأرداف', equipmentEn: 'Barbell + Squat Rack', equipmentAr: 'بار + حامل سكوات', sets: 3, reps: '10–12', restSeconds: 150, imageAsset: 'assets/workouts/exercises/barbell_squat.jpg'),
          WorkoutPlanExercise(id: 'ul_calf_raise_b', nameEn: 'Standing Calf Raise', nameAr: 'رفع السمانة أثناء الوقوف', muscleEn: 'Calves', muscleAr: 'السمانة', equipmentEn: 'Calf Raise Machine', equipmentAr: 'جهاز السمانة', sets: 5, reps: '15–20', restSeconds: 60, imageAsset: 'assets/workouts/exercises/standing_calf_raise.jpg'),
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
