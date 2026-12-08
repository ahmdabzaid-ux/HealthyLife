import 'package:flutter/material.dart';

import '../../models/workout_session.dart';
import '../../services/local_workout_history_repository.dart';
import '../../services/workout_history_repository.dart';
import 'workout_ui.dart';
import '../../app/app_palette.dart';
import '../../widgets/app_page_header.dart';
import '../../services/app_feedback.dart';

/// Exercise-level completion only: no weight inputs, per-set checkboxes,
/// rep-entry controls, or workout/rest countdown timers are shown here.
class WorkoutActiveScreen extends StatefulWidget {
  const WorkoutActiveScreen({
    super.key,
    required this.session,
    this.repository,
  });

  final WorkoutSession session;
  final WorkoutHistoryRepository? repository;

  @override
  State<WorkoutActiveScreen> createState() => _WorkoutActiveScreenState();
}

class _WorkoutActiveScreenState extends State<WorkoutActiveScreen> {
  late final WorkoutHistoryRepository _repository;
  late WorkoutSession _session;
  bool _saving = true;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? LocalWorkoutHistoryRepository();
    _session = widget.session.copyWith(
      status: WorkoutSessionStatus.inProgress,
      clearFinishedAt: true,
    );
    _persistSession();
  }

  Future<void> _persistSession() async {
    try {
      await _repository.saveSession(_session);
    } catch (error) {
      AppLog.warn('lib/screens/workouts/workout_active_screen.dart', error);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              workoutText(
                context,
                'Could not save workout progress. Please try again.',
                'تعذر حفظ تقدم التمرين. حاول مرة أخرى.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _toggleExercise(int index, bool isCompleted) async {
    if (_saving || _finishing) return;
    final updatedExercises = List<WorkoutSessionExercise>.from(
      _session.exercises,
    );
    updatedExercises[index] = updatedExercises[index].copyWith(
      isCompleted: isCompleted,
    );
    setState(() {
      _session = _session.copyWith(exercises: updatedExercises);
      _saving = true;
    });
    try {
      await _repository.saveSession(_session);
    } catch (error) {
      AppLog.warn('lib/screens/workouts/workout_active_screen.dart', error);
      if (!mounted) return;
      setState(() {
        updatedExercises[index] = updatedExercises[index].copyWith(
          isCompleted: !isCompleted,
        );
        _session = _session.copyWith(exercises: updatedExercises);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            workoutText(
              context,
              'Progress was not saved. Please try again.',
              'لم يتم حفظ التقدم. حاول مرة أخرى.',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool> _confirmIncompleteFinish() async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(
              workoutText(
                dialogContext,
                'Finish with incomplete exercises?',
                'إنهاء التمرين مع وجود حركات غير مكتملة؟',
              ),
            ),
            content: Text(
              workoutText(
                dialogContext,
                'The session will be saved as partially completed.',
                'سيتم حفظ الجلسة على أنها مكتملة جزئيًا.',
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(workoutText(dialogContext, 'Keep going', 'متابعة')),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(workoutText(dialogContext, 'Finish', 'إنهاء')),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _finishWorkout() async {
    if (_saving || _finishing || _session.exercises.isEmpty) return;
    final allCompleted = _session.completedExercises == _session.totalExercises;
    if (!allCompleted && !await _confirmIncompleteFinish()) return;

    setState(() => _finishing = true);
    final finishedSession = _session.copyWith(
      finishedAt: DateTime.now(),
      status: allCompleted
          ? WorkoutSessionStatus.completed
          : WorkoutSessionStatus.partiallyCompleted,
    );

    try {
      await _repository.saveSession(finishedSession);
      if (!mounted) return;
      setState(() => _session = finishedSession);
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          icon: Icon(
            Icons.emoji_events_rounded,
            color: WorkoutColors.primary,
            size: 38,
          ),
          title: Text(
            workoutText(dialogContext, 'Workout saved', 'تم حفظ التمرين'),
          ),
          content: Text(
            workoutText(
              dialogContext,
              '${finishedSession.completedExercises} of ${finishedSession.totalExercises} exercises completed (${(finishedSession.completionRatio * 100).round()}%).',
              'تم إكمال ${finishedSession.completedExercises} من ${finishedSession.totalExercises} تمرين (${(finishedSession.completionRatio * 100).round()}٪).',
            ),
            textAlign: TextAlign.center,
          ),
          actions: <Widget>[
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(workoutText(dialogContext, 'Done', 'تم')),
            ),
          ],
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (error) {
      AppLog.warn('lib/screens/workouts/workout_active_screen.dart', error);
      if (!mounted) return;
      setState(() => _finishing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            workoutText(
              context,
              'Could not finish and save this workout. Please try again.',
              'تعذر إنهاء التمرين وحفظه. حاول مرة أخرى.',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    final splitTitle = workoutText(
      context,
      _session.splitTitleEn,
      _session.splitTitleAr,
    );
    final dayTitle = workoutText(
      context,
      _session.dayTitleEn,
      _session.dayTitleAr,
    );

    return Scaffold(
      backgroundColor: WorkoutColors.background,
      appBar: AppPageHeader(
        title: workoutText(context, 'Active Workout', 'التمرين الحالي'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: <Widget>[
          WorkoutGlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  splitTitle,
                  style: TextStyle(
                    color: WorkoutColors.muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  dayTitle,
                  style: TextStyle(
                    color: WorkoutColors.text,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 15),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        workoutText(
                          context,
                          'Exercise progress',
                          'تقدم التمارين',
                        ),
                        style: TextStyle(
                          color: WorkoutColors.muted,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Text(
                      workoutIsArabic(context)
                          ? '${_session.completedExercises} من ${_session.totalExercises}'
                          : '${_session.completedExercises}/${_session.totalExercises}',
                      style: TextStyle(
                        color: WorkoutColors.text,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: _session.completionRatio,
                    minHeight: 8,
                    backgroundColor: WorkoutColors.paleBlue,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      WorkoutColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 17),
          WorkoutSectionTitle(
            title: workoutText(context, 'Your exercises', 'تمارين اليوم'),
          ),
          const SizedBox(height: 9),
          if (_session.exercises.isEmpty)
            WorkoutGlassCard(
              child: Text(
                workoutText(
                  context,
                  'This training day has no exercises yet.',
                  'لا يحتوي يوم التدريب هذا على تمارين مضافة بعد.',
                ),
                style: TextStyle(color: WorkoutColors.muted),
              ),
            )
          else
            ...List<Widget>.generate(_session.exercises.length, (index) {
              final exercise = _session.exercises[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: WorkoutGlassCard(
                  padding: const EdgeInsets.all(13),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(11),
                        child: SizedBox(
                          width: 76,
                          height: 78,
                          child: exercise.imageAsset == null
                              ? Container(
                                  color: WorkoutColors.paleBlue,
                                  child: Icon(
                                    Icons.fitness_center_rounded,
                                    color: WorkoutColors.primary,
                                  ),
                                )
                              : Image.asset(
                                  exercise.imageAsset!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    color: WorkoutColors.paleBlue,
                                    child: Icon(
                                      Icons.fitness_center_rounded,
                                      color: WorkoutColors.primary,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Checkbox(
                        value: exercise.isCompleted,
                        activeColor: WorkoutColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                        onChanged: (_saving || _finishing)
                            ? null
                            : (value) => _toggleExercise(index, value ?? false),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              workoutText(
                                context,
                                exercise.nameEn,
                                exercise.nameAr,
                              ),
                              style: TextStyle(
                                color: WorkoutColors.text,
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                decoration: exercise.isCompleted
                                    ? TextDecoration.lineThrough
                                    : TextDecoration.none,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${workoutText(context, exercise.muscleEn, exercise.muscleAr)} • ${workoutText(context, exercise.equipmentEn, exercise.equipmentAr)}',
                              style: TextStyle(
                                color: WorkoutColors.muted,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Wrap(
                              spacing: 7,
                              runSpacing: 5,
                              children: <Widget>[
                                _TargetChip(
                                  label: workoutText(
                                    context,
                                    '${exercise.sets} sets',
                                    '${exercise.sets} مجموعات',
                                  ),
                                ),
                                _TargetChip(
                                  label: workoutText(
                                    context,
                                    '${workoutNumericRange(exercise.reps)} reps',
                                    '${workoutNumericRange(exercise.reps)} تكرار',
                                  ),
                                ),
                                _TargetChip(
                                  label: workoutText(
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
                ),
              );
            }),
          const SizedBox(height: 10),
          WorkoutPrimaryButton(
            label: workoutText(context, 'Finish Workout', 'إنهاء التمرين'),
            icon: Icons.check_circle_outline_rounded,
            onPressed: (_saving || _finishing || _session.exercises.isEmpty)
                ? null
                : _finishWorkout,
          ),
          const SizedBox(height: 8),
          Text(
            workoutText(
              context,
              'Check an exercise only after completing all its sets and reps. Rest time is a reference only.',
              'حدد التمرين بعد إكمال جميع مجموعاته وتكراراته. وقت الراحة معلومة إرشادية فقط.',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: WorkoutColors.muted,
              fontSize: 13,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _TargetChip extends StatelessWidget {
  const _TargetChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: WorkoutColors.paleBlue,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: TextStyle(
        color: WorkoutColors.primaryDark,
        fontSize: 13,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}
