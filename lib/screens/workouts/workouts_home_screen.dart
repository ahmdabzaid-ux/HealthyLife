import 'package:flutter/material.dart';

import '../../models/workout_session.dart';
import '../../services/cardio_workout_history_repository.dart';
import '../../services/workout_catalog.dart';
import '../../services/workout_daily_summary.dart';
import '../../services/workout_history_repository.dart';
import 'cardio_training_screen.dart';
import 'workout_active_plan.dart';
import 'workout_history_screen.dart';
import 'workout_ui.dart';
import '../../app/app_palette.dart';

/// Main Workouts tab. The parent HomeScreen still owns the app bottom navigation.
///
/// The page has one place to start a workout (the current plan card) and one
/// place to change the plan (Explore), so nothing on it leads to the same list
/// twice.
class WorkoutsHomeScreen extends StatefulWidget {
  const WorkoutsHomeScreen({super.key, required this.onBack, this.repository});

  final VoidCallback onBack;
  final WorkoutHistoryRepository? repository;

  @override
  State<WorkoutsHomeScreen> createState() => _WorkoutsHomeScreenState();
}

class _WorkoutsHomeScreenState extends State<WorkoutsHomeScreen> {
  late final WorkoutHistoryRepository _repository;

  WorkoutDailySummary _summary = WorkoutDailySummary.empty;
  List<WorkoutSession> _recent = <WorkoutSession>[];
  ActivePlanDay? _activePlan;
  bool _loadingSummary = true;

  /// How many of the newest sessions the page shows before "all history".
  static const int _recentLimit = 5;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? CardioMergedWorkoutHistoryRepository();
    _load();
  }

  /// Reads the saved sessions so the summary and the recent list show real
  /// numbers, and the plan the user picked so the card can name it.
  Future<void> _load() async {
    ActivePlanDay? plan;
    try {
      plan = await loadActivePlanDay();
    } catch (_) {
      plan = null;
    }
    try {
      final List<WorkoutSession> sessions = await _repository.getSessions();
      if (!mounted) return;
      setState(() {
        _summary = WorkoutDailySummary.fromSessions(sessions);
        _recent = sessions.take(_recentLimit).toList();
        _activePlan = plan;
        _loadingSummary = false;
      });
    } catch (error) {
      debugPrint('Failed to load workout summary: $error');
      if (!mounted) return;
      setState(() {
        _activePlan = plan;
        _loadingSummary = false;
      });
    }
  }

  Future<void> _openStrength(BuildContext context) async {
    await openPlanCatalogue(context);
    if (mounted) await _load();
  }

  Future<void> _openCardio(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const CardioTrainingScreen()),
    );
    if (mounted) await _load();
  }

  Future<void> _openHistory(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const WorkoutHistoryScreen()),
    );
    if (mounted) await _load();
  }

  Future<void> _startPlan(BuildContext context) async {
    final plan = _activePlan;
    if (plan == null) {
      await _openStrength(context);
      return;
    }
    await openActivePlanDay(context, plan);
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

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
                    color: appPalette.surface,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      onTap: widget.onBack,
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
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
                      style: TextStyle(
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
                  style: TextStyle(
                    color: WorkoutColors.muted,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _CurrentPlanCard(
                active: _activePlan,
                onStart: () => _startPlan(context),
              ),
              const SizedBox(height: 17),
              WorkoutSectionTitle(
                title: workoutText(context, "Today's Summary", 'ملخص اليوم'),
              ),
              const SizedBox(height: 9),
              Row(
                children: <Widget>[
                  WorkoutSummaryMetric(
                    value: _loadingSummary ? '—' : '${_summary.workouts}',
                    label: workoutText(context, 'Workouts', 'تمارين'),
                    icon: Icons.fitness_center_rounded,
                  ),
                  const SizedBox(width: 8),
                  WorkoutSummaryMetric(
                    value: _loadingSummary ? '—' : '${_summary.minutes}',
                    label: workoutText(context, 'Minutes', 'دقائق'),
                    icon: Icons.schedule_rounded,
                  ),
                  const SizedBox(width: 8),
                  WorkoutSummaryMetric(
                    value: _loadingSummary ? '—' : '${_summary.exercises}',
                    label: workoutText(context, 'Exercises', 'حركات'),
                    icon: Icons.check_circle_outline_rounded,
                  ),
                ],
              ),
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
                        'All training splits',
                        'كل تقسيمات التدريب',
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
                      accent: appPalette.waterBlue,
                      onTap: () => _openCardio(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: <Widget>[
                  Expanded(
                    child: WorkoutSectionTitle(
                      title: workoutText(
                        context,
                        'Workout History',
                        'سجل التمارين',
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _openHistory(context),
                    style: TextButton.styleFrom(
                      foregroundColor: WorkoutColors.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: const Size(0, 44),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      workoutText(context, 'All history', 'كل السجل'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              if (_loadingSummary)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: WorkoutColors.primary,
                      ),
                    ),
                  ),
                )
              else if (_recent.isEmpty)
                _EmptyHistory(onOpen: () => _openHistory(context))
              else
                ..._groupedRecent(context),
            ],
          ),
        ),
      ),
    );
  }

  /// The recent sessions, with one date header per day.
  List<Widget> _groupedRecent(BuildContext context) {
    final widgets = <Widget>[];
    String? lastDay;
    for (final session in _recent) {
      final day = workoutLocalizedDate(context, session.startedAt);
      if (day != lastDay) {
        widgets.add(
          Padding(
            padding: EdgeInsets.only(
              top: widgets.isEmpty ? 4 : 12,
              bottom: 6,
            ),
            child: Text(
              day,
              style: TextStyle(
                color: WorkoutColors.muted,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        );
        lastDay = day;
      }
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _RecentSessionRow(
            session: session,
            onTap: () => _openHistory(context),
          ),
        ),
      );
    }
    return widgets;
  }
}

/// The blue card: the plan the user picked, what it holds for today, and the
/// one button that starts it.
class _CurrentPlanCard extends StatelessWidget {
  const _CurrentPlanCard({required this.active, required this.onStart});

  final ActivePlanDay? active;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final plan = active;
    final String title;
    final String subtitle;
    final String action;
    final IconData icon;

    if (plan == null) {
      title = workoutText(context, 'Choose a plan', 'اختار خطة');
      subtitle = workoutText(
        context,
        'Pick the training split that fits your week.',
        'اختار التقسيمة اللي تناسب أسبوعك.',
      );
      action = workoutText(context, 'Explore plans', 'استكشف الخطط');
      icon = Icons.explore_rounded;
    } else {
      title = workoutText(context, plan.titleEn, plan.titleAr);
      final dayTitle = workoutText(
        context,
        plan.dayTitleEn,
        plan.dayTitleAr,
      );
      if (plan.isRestDay) {
        subtitle = workoutText(
          context,
          'Today: $dayTitle',
          'النهاردة: $dayTitle',
        );
        action = workoutText(context, 'Open the plan', 'افتح الخطة');
      } else {
        subtitle = workoutText(
          context,
          'Today: $dayTitle · ${plan.exerciseCount} exercises',
          'النهاردة: $dayTitle · ${plan.exerciseCount} تمارين',
        );
        action = workoutText(context, 'Start a workout', 'ابدأ تمرين');
      }
      icon = plan.isRestDay
          ? Icons.bedtime_rounded
          : Icons.play_arrow_rounded;
    }

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[appPalette.waterBlue, appPalette.primary],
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
          Text(
            workoutText(context, 'Your current plan', 'خطتك الحالية'),
            style: TextStyle(
              color: appPalette.onPrimary.withValues(alpha: 0.92),
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: TextStyle(
                        color: appPalette.onPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: appPalette.onPrimary.withValues(alpha: 0.92),
                        fontSize: 13,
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
                child: Icon(icon, color: appPalette.onPrimary, size: 31),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 44,
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onStart,
              style: ElevatedButton.styleFrom(
                // The card is a blue gradient in both themes, so the button
                // stays white with the brand blue on it instead of following
                // the surface colour into the dark theme.
                backgroundColor: appPalette.onPrimary,
                foregroundColor: const Color(0xFF1748D8),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
              // The style sits on the label so the app's own font family still
              // applies instead of falling back to the system default.
              child: Text(
                action,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One row of the recent history list: a strength session or a cardio session.
class _RecentSessionRow extends StatelessWidget {
  const _RecentSessionRow({required this.session, required this.onTap});

  final WorkoutSession session;
  final VoidCallback onTap;

  bool get _isCardio => session.splitId == 'cardio';

  @override
  Widget build(BuildContext context) {
    final end = session.finishedAt ?? DateTime.now();
    final minutes = end.difference(session.startedAt).inMinutes;
    final parts = <String>[
      if (minutes > 0) workoutMinutesLabel(context, minutes),
      if (_isCardio && session.calories != null)
        workoutText(
          context,
          '${session.calories} kcal',
          '${session.calories} سعرة',
        ),
      if (!_isCardio && session.totalExercises > 0)
        workoutText(
          context,
          '${session.completedExercises} of ${session.totalExercises} exercises',
          '${session.completedExercises} من ${session.totalExercises} تمارين',
        ),
    ];
    final title = _isCardio
        ? workoutText(context, session.dayTitleEn, session.dayTitleAr)
        : '${workoutText(context, session.splitTitleEn, session.splitTitleAr)}'
              ' · ${workoutText(context, session.dayTitleEn, session.dayTitleAr)}';

    return Material(
      color: appPalette.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: WorkoutColors.border),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _isCardio
                      ? appPalette.tint(appPalette.waterBlue)
                      : WorkoutColors.paleBlue,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(
                  _isCardio
                      ? Icons.directions_run_rounded
                      : Icons.fitness_center_rounded,
                  size: 18,
                  color: _isCardio
                      ? appPalette.waterBlue
                      : WorkoutColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: WorkoutColors.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (parts.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        parts.join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: WorkoutColors.muted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: WorkoutColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: appPalette.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: WorkoutColors.border),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: WorkoutColors.paleBlue,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.history_rounded,
              color: WorkoutColors.primary,
              size: 19,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              workoutText(
                context,
                'No workouts saved yet. Your first session shows up here.',
                'لسه مفيش تمارين محفوظة. أول جلسة هتظهر هنا.',
              ),
              style: TextStyle(
                color: WorkoutColors.muted,
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
