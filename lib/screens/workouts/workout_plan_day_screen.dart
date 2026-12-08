import 'package:flutter/material.dart';

import '../../models/workout_plan.dart';
import '../../models/workout_session.dart';
import '../../services/local_workout_history_repository.dart';
import '../../services/workout_daily_summary.dart';
import '../../services/workout_history_repository.dart';
import 'workout_active_screen.dart';
import 'workout_ui.dart';
import '../../app/app_palette.dart';
import '../../widgets/app_page_header.dart';
import '../../services/app_feedback.dart';

/// Exercise list for one day of any implemented split. Same layout and session
/// handling as the Bro Split day screen.
class WorkoutPlanDayScreen extends StatefulWidget {
  const WorkoutPlanDayScreen({
    super.key,
    required this.plan,
    required this.day,
    this.repository,
  });

  final WorkoutPlan plan;
  final WorkoutPlanDay day;
  final WorkoutHistoryRepository? repository;

  @override
  State<WorkoutPlanDayScreen> createState() => _WorkoutPlanDayScreenState();
}

class _WorkoutPlanDayScreenState extends State<WorkoutPlanDayScreen> {
  late final WorkoutHistoryRepository _repository;
  bool _openingWorkout = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? LocalWorkoutHistoryRepository();
  }

  Future<void> _startWorkout() async {
    if (_openingWorkout ||
        widget.day.isRestDay ||
        widget.day.exercises.isEmpty) {
      return;
    }
    setState(() => _openingWorkout = true);
    try {
      final sessions = await _repository.getSessions();
      final open =
          sessions
              .where(
                (session) =>
                    session.splitId == widget.plan.splitId &&
                    session.id.startsWith(
                      '${widget.plan.splitId}_${widget.day.id}_',
                    ) &&
                    session.status == WorkoutSessionStatus.inProgress,
              )
              .toList()
            ..sort((a, b) => b.startedAt.compareTo(a.startedAt));

      WorkoutSession? session;
      if (open.isNotEmpty) {
        final existing = open.first;
        final bool? resume = await _askAboutOpenSession(existing);
        if (!mounted) return;
        if (resume == null) return;
        if (resume) {
          // Continuing a workout started on an earlier day moves it to today so
          // the history entry carries today's date.
          final bool earlierDay = !WorkoutDailySummary.isSameDay(
            existing.startedAt,
            DateTime.now(),
          );
          session = earlierDay
              ? existing.copyWith(startedAt: DateTime.now())
              : existing;
          if (earlierDay) await _repository.saveSession(session);
        } else {
          // Close the abandoned session so it stops counting as in progress.
          await _repository.saveSession(
            existing.copyWith(
              finishedAt: DateTime.now(),
              status: existing.completedExercises == existing.totalExercises
                  ? WorkoutSessionStatus.completed
                  : WorkoutSessionStatus.partiallyCompleted,
            ),
          );
        }
      }

      session ??= WorkoutSession(
        id: '${widget.plan.splitId}_${widget.day.id}_${DateTime.now().microsecondsSinceEpoch}',
        splitId: widget.plan.splitId,
        splitTitleEn: widget.plan.titleEn,
        splitTitleAr: widget.plan.titleAr,
        dayTitleEn: widget.day.titleEn,
        dayTitleAr: widget.day.titleAr,
        startedAt: DateTime.now(),
        exercises: widget.day.exercises
            .map(
              (exercise) => WorkoutSessionExercise(
                id: exercise.id,
                nameEn: exercise.nameEn,
                nameAr: exercise.nameAr,
                muscleEn: exercise.muscleEn,
                muscleAr: exercise.muscleAr,
                equipmentEn: exercise.equipmentEn,
                equipmentAr: exercise.equipmentAr,
                sets: exercise.sets,
                reps: exercise.reps,
                restSeconds: exercise.restSeconds,
                imageAsset: exercise.imageAsset,
              ),
            )
            .toList(),
      );

      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              WorkoutActiveScreen(session: session!, repository: _repository),
        ),
      );
    } catch (error) {
      AppLog.warn('lib/screens/workouts/workout_plan_day_screen.dart', error);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            workoutText(
              context,
              'Could not open this workout. Please try again.',
              'تعذر فتح التمرين. حاول مرة أخرى.',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _openingWorkout = false);
    }
  }

  /// Asks what to do with a workout that was started and never finished.
  /// Returns true to continue it, false to start a new one, null to cancel.
  Future<bool?> _askAboutOpenSession(WorkoutSession existing) {
    final bool earlierDay = !WorkoutDailySummary.isSameDay(
      existing.startedAt,
      DateTime.now(),
    );
    final String dateLabel = workoutLocalizedDate(context, existing.startedAt);
    final String progress = workoutExerciseProgressLabel(
      context,
      existing.completedExercises,
      existing.totalExercises,
    );

    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          workoutText(dialogContext, 'Open workout found', 'يوجد تمرين مفتوح'),
        ),
        content: Text(
          earlierDay
              ? workoutText(
                  dialogContext,
                  'You started this workout on $dateLabel and stopped at $progress. Continuing it dates it today. Starting a new one saves the old session as partially completed.',
                  'يوجد تمرين بدأته يوم $dateLabel وتوقفت عند $progress. إذا أكملت، سيُسجَّل بتاريخ اليوم؛ وإذا بدأت تمريناً جديداً، سيُحفَظ القديم في السجل كمكتمل جزئياً.',
                )
              : workoutText(
                  dialogContext,
                  'You started this workout on $dateLabel and stopped at $progress. Continue it or start a new one?',
                  'بدأت هذا التمرين يوم $dateLabel وتوقفت عند $progress. هل تريد إكماله أم بدء تمرين جديد؟',
                ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              workoutText(dialogContext, 'Start new', 'ابدأ من جديد'),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(workoutText(dialogContext, 'Continue', 'أكمل التمرين')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    final day = widget.day;
    final totalSets = day.totalSets;
    final rests = day.exercises.map((exercise) => exercise.restSeconds).toList()
      ..sort();
    final restRange = rests.isEmpty
        ? '60–120'
        : (rests.first == rests.last
              ? '${rests.first}'
              : '${rests.first}–${rests.last}');
    return Scaffold(
      backgroundColor: WorkoutColors.background,
      appBar: AppPageHeader(
        title: workoutText(context, day.titleEn, day.titleAr),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: <Widget>[
          WorkoutGlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.calendar_today_rounded,
                  color: WorkoutColors.primary,
                  size: 18,
                ),
                const SizedBox(width: 9),
                Text(
                  workoutText(
                    context,
                    'Plan Day ${day.dayNumber} • ${day.dayEn}',
                    'اليوم ${day.dayNumber} • ${day.dayAr}',
                  ),
                  style: TextStyle(
                    color: WorkoutColors.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (day.isRestDay) ...<Widget>[
            WorkoutGlassCard(
              padding: const EdgeInsets.all(22),
              child: Column(
                children: <Widget>[
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: WorkoutColors.paleBlue,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Icon(
                      Icons.bedtime_rounded,
                      color: WorkoutColors.primary,
                      size: 38,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    workoutText(context, 'Recovery Day', 'يوم استشفاء'),
                    style: TextStyle(
                      color: WorkoutColors.text,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    workoutText(
                      context,
                      'There is no scheduled strength workout today. Prioritize sleep, hydration, and recovery. Optional gentle mobility or an easy walk is enough.',
                      'لا يوجد تمرين حديد مُحدد اليوم. اهتم بالنوم والترطيب والاستشفاء. يمكن الاكتفاء بحركة خفيفة أو مشي هادئ عند الرغبة.',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: WorkoutColors.muted,
                      fontSize: 13,
                      height: 1.55,
                    ),
                  ),
                ],
              ),
            ),
          ] else ...<Widget>[
            WorkoutGlassCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    workoutText(context, day.focusEn, day.focusAr),
                    style: TextStyle(
                      color: WorkoutColors.text,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: <Widget>[
                      _DayChip(
                        label:
                            '${day.exercises.length} ${workoutText(context, 'Exercises', 'تمارين')}',
                      ),
                      _DayChip(
                        label:
                            '$totalSets ${workoutText(context, 'Total Sets', 'مجموعات')}',
                      ),
                      _DayChip(
                        label: workoutText(
                          context,
                          'Rest: ${workoutNumericRange(restRange)} sec',
                          'الراحة: ${workoutNumericRange(restRange)} ثانية',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            WorkoutSectionTitle(
              title: workoutText(context, 'Exercise List', 'قائمة التمارين'),
            ),
            const SizedBox(height: 9),
            ...day.exercises.asMap().entries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ExercisePreviewCard(
                  exercise: entry.value,
                  index: entry.key + 1,
                ),
              ),
            ),
            const SizedBox(height: 5),
            WorkoutPrimaryButton(
              label: _openingWorkout
                  ? workoutText(context, 'Opening...', 'جارٍ الفتح...')
                  : workoutText(context, 'Start Workout', 'ابدأ التمرين'),
              icon: Icons.play_arrow_rounded,
              onPressed: _openingWorkout ? () {} : _startWorkout,
            ),
            const SizedBox(height: 8),
            Text(
              workoutText(
                context,
                'This is a preview. Exercise checkmarks appear only after you start the workout.',
                'هذه معاينة للتمارين فقط. علامات الإنجاز ستظهر بعد بدء التمرين.',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: WorkoutColors.muted,
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ExercisePreviewCard extends StatelessWidget {
  const _ExercisePreviewCard({required this.exercise, required this.index});
  final WorkoutPlanExercise exercise;
  final int index;

  @override
  Widget build(BuildContext context) => WorkoutGlassCard(
    padding: const EdgeInsets.all(11),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: Image.asset(
            exercise.imageAsset,
            width: 112,
            height: 102,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              width: 112,
              height: 102,
              color: WorkoutColors.paleBlue,
              child: Icon(
                Icons.fitness_center_rounded,
                color: WorkoutColors.primary,
                size: 30,
              ),
            ),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '$index. ${workoutText(context, exercise.nameEn, exercise.nameAr)}',
                style: TextStyle(
                  color: WorkoutColors.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${workoutText(context, exercise.muscleEn, exercise.muscleAr)} • ${workoutText(context, exercise.equipmentEn, exercise.equipmentAr)}',
                style: TextStyle(
                  color: WorkoutColors.muted,
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 5,
                children: <Widget>[
                  _MiniChip(
                    text:
                        '${exercise.sets} ${workoutText(context, 'Sets', 'مجموعات')}',
                  ),
                  _MiniChip(
                    text:
                        '${workoutNumericRange(exercise.reps)} ${workoutText(context, 'Reps', 'تكرار')}',
                  ),
                  _MiniChip(
                    text: workoutText(
                      context,
                      'Rest ${exercise.restSeconds}s',
                      'راحة ${exercise.restSeconds} ثانية',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _DayChip extends StatelessWidget {
  const _DayChip({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => _MiniChip(text: label);
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: WorkoutColors.paleBlue,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: WorkoutColors.primaryDark,
        fontSize: 13,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}
