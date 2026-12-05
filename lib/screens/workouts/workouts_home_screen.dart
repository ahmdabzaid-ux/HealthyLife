import 'package:flutter/material.dart';

import '../../models/workout_models.dart';
import '../../services/workout_catalog.dart';
import 'cardio_training_screen.dart';
import 'workout_history_screen.dart';
import 'workout_split_preview_screen.dart';
import 'workout_splits_screen.dart';
import 'workout_ui.dart';

/// Main Workouts tab. The parent HomeScreen still owns the app bottom navigation.
class WorkoutsHomeScreen extends StatelessWidget {
  const WorkoutsHomeScreen({super.key, required this.onBack});

  final VoidCallback onBack;

  // Strength Training opens the single searchable strength-plan catalogue.
  void _openStrength(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const WorkoutSplitsScreen()),
    );
  }

  void _openCardio(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const CardioTrainingScreen()),
    );
  }

  void _openAllSplits(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const WorkoutSplitsScreen()),
    );
  }

  void _openHistory(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const WorkoutHistoryScreen()),
    );
  }

  void _openSplit(BuildContext context, WorkoutSplit split) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WorkoutSplitPreviewScreen(split: split),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = workoutIsArabic(context);
    final splits = WorkoutCatalog.splits;

    return Scaffold(
      backgroundColor: WorkoutColors.background,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 13, 16, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      onTap: onBack,
                      borderRadius: BorderRadius.circular(14),
                      child: const SizedBox(
                        width: 42,
                        height: 42,
                        child: Center(
                          child: IconTheme(
                            data: IconThemeData(
                              color: WorkoutColors.text,
                              size: 23,
                            ),
                            child: BackButtonIcon(),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      workoutText(context, 'Workouts', 'التمارين'),
                      style: const TextStyle(
                        color: WorkoutColors.text,
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 52),
                child: Text(
                  workoutText(
                    context,
                    'Plan your training and keep track of your activity.',
                    'نظّم تدريباتك وتابع نشاطك الرياضي.',
                  ),
                  style: const TextStyle(
                    color: WorkoutColors.muted,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _BuildPlanBanner(onPressed: () => _openStrength(context)),
              const SizedBox(height: 17),
              WorkoutSectionTitle(
                title: workoutText(context, "Today's Summary", 'ملخص اليوم'),
              ),
              const SizedBox(height: 9),
              Row(
                children: <Widget>[
                  WorkoutSummaryMetric(
                    value: '0',
                    label: workoutText(context, 'Workouts', 'تمارين'),
                    icon: Icons.fitness_center_rounded,
                  ),
                  const SizedBox(width: 8),
                  WorkoutSummaryMetric(
                    value: '0',
                    label: workoutText(context, 'Minutes', 'دقائق'),
                    icon: Icons.schedule_rounded,
                  ),
                  const SizedBox(width: 8),
                  WorkoutSummaryMetric(
                    value: '0',
                    label: workoutText(context, 'Exercises', 'حركات'),
                    icon: Icons.check_circle_outline_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _WorkoutHistoryShortcut(onPressed: () => _openHistory(context)),
              const SizedBox(height: 18),
              WorkoutSectionTitle(
                title: workoutText(
                  context,
                  'Explore Workouts',
                  'استكشف التمارين',
                ),
              ),
              const SizedBox(height: 9),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: WorkoutFeatureCard(
                      title: workoutText(
                        context,
                        'Strength Training',
                        'تمارين الحديد',
                      ),
                      subtitle: workoutText(
                        context,
                        'Explore training splits',
                        'استكشف تقسيمات التدريب',
                      ),
                      icon: Icons.fitness_center_rounded,
                      imageAsset: WorkoutCatalog.strengthImage,
                      onTap: () => _openStrength(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: WorkoutFeatureCard(
                      title: workoutText(
                        context,
                        'Cardio Training',
                        'تمارين الكارديو',
                      ),
                      subtitle: workoutText(
                        context,
                        'Explore cardio activities',
                        'استكشف أنشطة الكارديو',
                      ),
                      icon: Icons.directions_run_rounded,
                      imageAsset: WorkoutCatalog.cardioImage,
                      accent: const Color(0xFF1687FF),
                      onTap: () => _openCardio(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              WorkoutSectionTitle(
                title: workoutText(
                  context,
                  'Featured Workout Splits',
                  'تقسيمات التمرين المميزة',
                ),
                actionLabel: workoutText(context, 'View All', 'عرض الكل'),
                onAction: () => _openAllSplits(context),
              ),
              const SizedBox(height: 9),
              SizedBox(
                height: 205,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: splits.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, index) => SizedBox(
                    width: 164,
                    child: WorkoutSplitCard(
                      compact: true,
                      split: splits[index],
                      onTap: () => _openSplit(context, splits[index]),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              WorkoutGlassCard(
                padding: const EdgeInsets.all(13),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Icon(
                      Icons.info_outline_rounded,
                      color: WorkoutColors.primary,
                      size: 19,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        isArabic
                            ? 'اختر التقسيمة التي تناسبك. سيتم إضافة تفاصيل أيام التدريب والتمارين لكل تقسيمة بعد مراجعة الجداول.'
                            : 'Explore the split that suits you. Training days and exercise details will be added after the schedules are reviewed.',
                        style: const TextStyle(
                          color: WorkoutColors.muted,
                          fontSize: 10.5,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WorkoutHistoryShortcut extends StatelessWidget {
  const _WorkoutHistoryShortcut({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(17),
    child: InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: WorkoutColors.border),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: WorkoutColors.paleBlue,
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.history_rounded,
                color: WorkoutColors.primary,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    workoutText(context, 'Workout History', 'سجل التمارين'),
                    style: const TextStyle(
                      color: WorkoutColors.text,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    workoutText(
                      context,
                      'Review previous workout sessions',
                      'راجع جلسات التمرين السابقة',
                    ),
                    style: const TextStyle(
                      color: WorkoutColors.muted,
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: WorkoutColors.muted,
              size: 22,
            ),
          ],
        ),
      ),
    ),
  );
}

class _BuildPlanBanner extends StatelessWidget {
  const _BuildPlanBanner({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[Color(0xFF347EFF), Color(0xFF174FE4)],
      ),
      borderRadius: BorderRadius.circular(22),
      boxShadow: const <BoxShadow>[
        BoxShadow(
          color: Color(0x29245BFF),
          blurRadius: 16,
          offset: Offset(0, 7),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    workoutText(
                      context,
                      'Build Your Training Plan',
                      'أنشئ خطتك التدريبية',
                    ),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    workoutText(
                      context,
                      'Choose a training style that matches your goals.',
                      'اختر نظام تدريب يناسب أهدافك.',
                    ),
                    style: const TextStyle(
                      color: Color(0xFFEAF1FF),
                      fontSize: 11.5,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 55,
              height: 55,
              decoration: BoxDecoration(
                color: const Color(0x2EFFFFFF),
                borderRadius: BorderRadius.circular(17),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.event_available_rounded,
                color: Colors.white,
                size: 31,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 40,
          child: ElevatedButton.icon(
            onPressed: onPressed,
            icon: const Icon(Icons.explore_rounded, size: 17),
            label: Text(
              workoutText(
                context,
                'Explore Training Plans',
                'استكشف الخطط التدريبية',
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: WorkoutColors.primary,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              textStyle: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
