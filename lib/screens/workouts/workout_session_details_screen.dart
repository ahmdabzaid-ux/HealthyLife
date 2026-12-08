import 'package:flutter/material.dart';

import '../../models/workout_session.dart';
import '../../services/local_workout_history_repository.dart';
import '../../services/workout_history_repository.dart';
import 'workout_active_screen.dart';
import 'workout_ui.dart';
import '../../app/app_palette.dart';
import '../../widgets/app_page_header.dart';
import '../../services/app_feedback.dart';

class WorkoutSessionDetailsScreen extends StatefulWidget {
  const WorkoutSessionDetailsScreen({
    super.key,
    required this.session,
    this.repository,
  });

  final WorkoutSession session;
  final WorkoutHistoryRepository? repository;

  @override
  State<WorkoutSessionDetailsScreen> createState() =>
      _WorkoutSessionDetailsScreenState();
}

class _WorkoutSessionDetailsScreenState
    extends State<WorkoutSessionDetailsScreen> {
  late final WorkoutHistoryRepository _repository;
  late WorkoutSession _session;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? LocalWorkoutHistoryRepository();
    _session = widget.session;
  }

  String _statusLabel(BuildContext context) {
    switch (_session.status) {
      case WorkoutSessionStatus.completed:
        return workoutText(context, 'Completed', 'مكتمل');
      case WorkoutSessionStatus.partiallyCompleted:
        return workoutText(context, 'Partially completed', 'مكتمل جزئيًا');
      case WorkoutSessionStatus.inProgress:
        return workoutText(context, 'In progress', 'قيد التنفيذ');
    }
  }

  Future<void> _reload() async {
    final WorkoutSession? saved = await _repository.getSessionById(_session.id);
    if (!mounted) return;
    if (saved == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _session = saved);
  }

  Future<void> _resume() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              WorkoutActiveScreen(session: _session, repository: _repository),
        ),
      );
      if (!mounted) return;
      await _reload();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirmFinish() async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(
              workoutText(
                dialogContext,
                'Finish this workout?',
                'إنهاء التمرين؟',
              ),
            ),
            content: Text(
              _session.completedExercises == _session.totalExercises
                  ? workoutText(
                      dialogContext,
                      'All exercises are done, so the session will be saved as completed.',
                      'اكتملت كل التمارين، فسيتم حفظ الجلسة كمكتملة.',
                    )
                  : workoutText(
                      dialogContext,
                      'The session will be saved as partially completed.',
                      'سيتم حفظ الجلسة على أنها مكتملة جزئيًا.',
                    ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(workoutText(dialogContext, 'Cancel', 'إلغاء')),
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

  Future<void> _finish() async {
    if (_busy || _session.status != WorkoutSessionStatus.inProgress) return;
    if (!await _confirmFinish()) return;
    setState(() => _busy = true);
    final bool allCompleted =
        _session.completedExercises == _session.totalExercises;
    final WorkoutSession finished = _session.copyWith(
      finishedAt: DateTime.now(),
      status: allCompleted
          ? WorkoutSessionStatus.completed
          : WorkoutSessionStatus.partiallyCompleted,
    );
    try {
      await _repository.saveSession(finished);
      if (!mounted) return;
      setState(() => _session = finished);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            workoutText(context, 'Workout saved', 'تم حفظ التمرين'),
          ),
        ),
      );
    } catch (error) {
      AppLog.warn(
        'lib/screens/workouts/workout_session_details_screen.dart',
        error,
      );
      if (!mounted) return;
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
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirmDelete() async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(
              workoutText(dialogContext, 'Delete this session?', 'حذف الجلسة؟'),
            ),
            content: Text(
              workoutText(
                dialogContext,
                'This removes it from your workout history. This cannot be undone.',
                'سيتم حذفها من سجل التمارين، ولا يمكن استعادتها.',
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(workoutText(dialogContext, 'Cancel', 'إلغاء')),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(workoutText(dialogContext, 'Delete', 'حذف')),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _delete() async {
    if (_busy) return;
    if (!await _confirmDelete()) return;
    setState(() => _busy = true);
    try {
      await _repository.deleteSession(_session.id);
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (error) {
      AppLog.warn(
        'lib/screens/workouts/workout_session_details_screen.dart',
        error,
      );
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            workoutText(
              context,
              'Could not delete this session. Please try again.',
              'تعذر حذف الجلسة. حاول مرة أخرى.',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    final String splitTitle = workoutText(
      context,
      _session.splitTitleEn,
      _session.splitTitleAr,
    );
    final String dayTitle = workoutText(
      context,
      _session.dayTitleEn,
      _session.dayTitleAr,
    );
    final bool inProgress = _session.status == WorkoutSessionStatus.inProgress;

    return Scaffold(
      backgroundColor: WorkoutColors.background,
      appBar: AppPageHeader(
        title: workoutText(context, 'Workout Details', 'تفاصيل التمرين'),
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
                    color: WorkoutColors.text,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  dayTitle,
                  style: TextStyle(
                    color: WorkoutColors.muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    _InfoChip(
                      icon: Icons.calendar_today_rounded,
                      label: workoutLocalizedDate(context, _session.startedAt),
                    ),
                    _InfoChip(
                      icon: Icons.check_circle_outline_rounded,
                      label: _statusLabel(context),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        workoutText(
                          context,
                          'Exercises completed',
                          'التمارين المكتملة',
                        ),
                        style: TextStyle(
                          color: WorkoutColors.muted,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      workoutIsArabic(context)
                          ? '${_session.completedExercises} من ${_session.totalExercises}'
                          : '${_session.completedExercises}/${_session.totalExercises}',
                      style: TextStyle(
                        color: WorkoutColors.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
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
          if (inProgress) ...<Widget>[
            const SizedBox(height: 14),
            WorkoutPrimaryButton(
              label: workoutText(context, 'Resume Workout', 'استكمال التمرين'),
              icon: Icons.play_arrow_rounded,
              onPressed: _busy ? () {} : _resume,
            ),
            const SizedBox(height: 4),
            Center(
              child: TextButton.icon(
                onPressed: _busy ? null : _finish,
                icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                label: Text(
                  workoutText(context, 'Finish workout', 'إنهاء التمرين'),
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          WorkoutSectionTitle(
            title: workoutText(context, 'Exercise list', 'قائمة التمارين'),
          ),
          const SizedBox(height: 10),
          if (_session.exercises.isEmpty)
            WorkoutGlassCard(
              child: Text(
                workoutText(
                  context,
                  'No exercise details were saved for this session.',
                  'لم يتم حفظ تفاصيل تمارين لهذه الجلسة.',
                ),
                style: TextStyle(color: WorkoutColors.muted),
              ),
            )
          else
            ..._session.exercises.map(
              (exercise) => Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: WorkoutGlassCard(
                  padding: const EdgeInsets.all(13),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          width: 68,
                          height: 68,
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
                                  errorBuilder: (_, _, _) => Container(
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
                      Icon(
                        exercise.isCompleted
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: exercise.isCompleted
                            ? appPalette.green
                            : WorkoutColors.muted,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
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
                            const SizedBox(height: 6),
                            Text(
                              workoutText(
                                context,
                                '${exercise.sets} sets × ${workoutNumericRange(exercise.reps)} reps  •  Rest ${exercise.restSeconds}s',
                                '${exercise.sets} مجموعات × ${workoutNumericRange(exercise.reps)} تكرار  •  راحة ${exercise.restSeconds} ثانية',
                              ),
                              style: TextStyle(
                                color: WorkoutColors.primary,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 10),
          Center(
            child: TextButton.icon(
              onPressed: _busy ? null : _delete,
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              label: Text(workoutText(context, 'Delete session', 'حذف الجلسة')),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            inProgress
                ? workoutText(
                    context,
                    'You can resume, finish or delete this session.',
                    'يمكنك إكمال التمرين أو إنهاؤه أو حذف الجلسة.',
                  )
                : workoutText(
                    context,
                    'This is a saved record of a finished workout session. You can delete it from your history.',
                    'هذا سجل محفوظ لجلسة تمرين منتهية، ويمكنك حذفه من السجل.',
                  ),
            textAlign: TextAlign.center,
            style: TextStyle(color: WorkoutColors.muted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: WorkoutColors.paleBlue,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 14, color: WorkoutColors.primary),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            color: WorkoutColors.primaryDark,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}
