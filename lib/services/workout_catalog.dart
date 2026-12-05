import 'package:flutter/material.dart';

import '../models/workout_models.dart';

/// Static metadata for the Workouts library. Training-day content will be
/// supplied and added as a separate plan phase; no default split is selected.
class WorkoutCatalog {
  WorkoutCatalog._();

  static const String strengthImage = 'assets/workouts/strength_training.jpg';
  static const String cardioImage = 'assets/workouts/cardio_training.jpg';

  static const List<WorkoutSplit> splits = <WorkoutSplit>[
    WorkoutSplit(
      id: 'bro_split',
      titleEn: 'Bro Split',
      titleAr: 'Bro Split',
      descriptionEn: 'A split organized around individual muscle groups.',
      descriptionAr: 'تقسيمة تعتمد على تخصيص التدريب لمجموعات عضلية منفصلة.',
      icon: Icons.fitness_center_rounded,
      imageAsset: 'assets/workouts/bro_split.jpg',
    ),
    WorkoutSplit(
      id: 'arnold_split',
      titleEn: 'Arnold Split',
      titleAr: 'Arnold Split',
      descriptionEn: 'A classic bodybuilding split option.',
      descriptionAr: 'تقسيمة كلاسيكية من تقسيمات كمال الأجسام.',
      icon: Icons.sports_gymnastics_rounded,
      imageAsset: 'assets/workouts/arnold_split.jpg',
    ),
    WorkoutSplit(
      id: 'anterior_posterior',
      titleEn: 'Anterior / Posterior',
      titleAr: 'Anterior / Posterior',
      descriptionEn: 'Organizes training by front and back muscle groups.',
      descriptionAr: 'تقسيمة تعتمد على عضلات الجزء الأمامي والخلفي.',
      icon: Icons.accessibility_new_rounded,
      imageAsset: 'assets/workouts/anterior_posterior.jpg',
    ),
    WorkoutSplit(
      id: 'push_pull_legs',
      titleEn: 'Push / Pull / Legs',
      titleAr: 'Push / Pull / Legs',
      descriptionEn: 'Groups training into push, pull, and leg sessions.',
      descriptionAr: 'تقسيمة تجمع التدريب في أيام دفع وسحب وأرجل.',
      icon: Icons.fitness_center_rounded,
      imageAsset: 'assets/workouts/push_pull_legs.jpg',
    ),
    WorkoutSplit(
      id: 'upper_lower',
      titleEn: 'Upper / Lower',
      titleAr: 'Upper / Lower',
      descriptionEn: 'Separates upper-body and lower-body training.',
      descriptionAr: 'تقسيمة تفصل تدريب الجزء العلوي عن الجزء السفلي.',
      icon: Icons.accessibility_rounded,
      imageAsset: 'assets/workouts/upper_lower.jpg',
    ),
  ];

  static const List<CardioActivity> cardioActivities = <CardioActivity>[
    CardioActivity(
      id: 'walking',
      titleEn: 'Walking',
      titleAr: 'المشي',
      descriptionEn: 'Walking sessions',
      descriptionAr: 'جلسات المشي',
      icon: Icons.directions_walk_rounded,
    ),
    CardioActivity(
      id: 'running',
      titleEn: 'Running',
      titleAr: 'الجري',
      descriptionEn: 'Outdoor or indoor running',
      descriptionAr: 'الجري داخل أو خارج المنزل',
      icon: Icons.directions_run_rounded,
    ),
    CardioActivity(
      id: 'cycling',
      titleEn: 'Cycling',
      titleAr: 'ركوب الدراجة',
      descriptionEn: 'Indoor or outdoor cycling',
      descriptionAr: 'ركوب الدراجة داخل أو خارج المنزل',
      icon: Icons.directions_bike_rounded,
    ),
    CardioActivity(
      id: 'treadmill',
      titleEn: 'Treadmill',
      titleAr: 'المشاية',
      descriptionEn: 'Treadmill sessions',
      descriptionAr: 'جلسات المشاية الكهربائية',
      icon: Icons.speed_rounded,
    ),
    CardioActivity(
      id: 'elliptical',
      titleEn: 'Elliptical',
      titleAr: 'الإليبتيكال',
      descriptionEn: 'Elliptical machine sessions',
      descriptionAr: 'جلسات جهاز الإليبتيكال',
      icon: Icons.monitor_heart_rounded,
    ),
    CardioActivity(
      id: 'stair_climber',
      titleEn: 'Stair Climber',
      titleAr: 'جهاز صعود السلالم',
      descriptionEn: 'Stair-climbing sessions',
      descriptionAr: 'جلسات جهاز صعود السلالم',
      icon: Icons.stairs_rounded,
    ),
    CardioActivity(
      id: 'swimming',
      titleEn: 'Swimming',
      titleAr: 'السباحة',
      descriptionEn: 'Swimming sessions',
      descriptionAr: 'جلسات السباحة',
      icon: Icons.pool_rounded,
    ),
    CardioActivity(
      id: 'jump_rope',
      titleEn: 'Jump Rope',
      titleAr: 'نط الحبل',
      descriptionEn: 'Jump-rope sessions',
      descriptionAr: 'جلسات نط الحبل',
      icon: Icons.sports_martial_arts_rounded,
    ),
  ];
}
