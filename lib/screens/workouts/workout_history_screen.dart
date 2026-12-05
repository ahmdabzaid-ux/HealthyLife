import 'package:flutter/material.dart';

import '../../models/workout_session.dart';
import '../../services/local_workout_history_repository.dart';
import '../../services/workout_history_repository.dart';
import 'workout_active_screen.dart';
import 'workout_session_details_screen.dart';
import 'workout_ui.dart';

class WorkoutHistoryScreen extends StatefulWidget {
  const WorkoutHistoryScreen({super.key, this.repository});

  final WorkoutHistoryRepository? repository;

  @override
  State<WorkoutHistoryScreen> createState() => _WorkoutHistoryScreenState();
}

class _WorkoutHistoryScreenState extends State<WorkoutHistoryScreen> {
  late final WorkoutHistoryRepository _repository;
  late Future<List<WorkoutSession>> _sessionsFuture;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? LocalWorkoutHistoryRepository();
    _sessionsFuture = _repository.getSessions();
  }

  Future<void> _refresh() async {
    setState(() => _sessionsFuture = _repository.getSessions());
    await _sessionsFuture;
  }

  Future<void> _openDetails(WorkoutSession session) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WorkoutSessionDetailsScreen(session: session),
      ),
    );
  }

  Future<void> _resumeSession(WorkoutSession session) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            WorkoutActiveScreen(session: session, repository: _repository),
      ),
    );
    if (mounted) await _refresh();
  }

  String _date(DateTime date, bool isArabic) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();
    return isArabic ? '$day/$month/$year' : '$month/$day/$year';
  }

  String _statusLabel(BuildContext context, WorkoutSession session) {
    switch (session.status) {
      case WorkoutSessionStatus.completed:
        return workoutText(context, 'Completed', 'مكتمل');
      case WorkoutSessionStatus.partiallyCompleted:
        return workoutText(context, 'Partially completed', 'مكتمل جزئيًا');
      case WorkoutSessionStatus.inProgress:
        return workoutText(context, 'In progress', 'قيد التنفيذ');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = workoutIsArabic(context);

    return Scaffold(
      backgroundColor: WorkoutColors.background,
      appBar: WorkoutPageAppBar(
        title: workoutText(context, 'Workout History', 'سجل التمارين'),
      ),
      body: FutureBuilder<List<WorkoutSession>>(
        future: _sessionsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: WorkoutColors.primary),
            );
          }
          if (snapshot.hasError) {
            return _ErrorState(onRetry: _refresh);
          }

          final sessions = snapshot.data ?? <WorkoutSession>[];
          if (sessions.isEmpty) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 32, 20, 28),
              children: <Widget>[
                const SizedBox(height: 45),
                Container(
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    color: WorkoutColors.paleBlue,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: const Icon(
                    Icons.history_rounded,
                    size: 46,
                    color: WorkoutColors.primary,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  workoutText(
                    context,
                    'No workout history yet',
                    'لسه مفيش سجل للتمارين',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: WorkoutColors.text,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  workoutText(
                    context,
                    'Your saved Bro Split sessions will appear here. In-progress workouts can be resumed.',
                    'جلسات Bro Split المحفوظة هتظهر هنا، ويمكنك استكمال التمارين قيد التنفيذ.',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: WorkoutColors.muted,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 18),
                Center(
                  child: TextButton.icon(
                    onPressed: _refresh,
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(workoutText(context, 'Refresh', 'تحديث')),
                  ),
                ),
              ],
            );
          }

          return RefreshIndicator(
            color: WorkoutColors.primary,
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: <Widget>[
                WorkoutGlassCard(
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        Icons.insights_rounded,
                        color: WorkoutColors.primary,
                        size: 25,
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Text(
                          workoutText(
                            context,
                            '${sessions.length} saved workout sessions',
                            '${sessions.length} جلسة تمرين محفوظة',
                          ),
                          style: const TextStyle(
                            color: WorkoutColors.text,
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                ...sessions.map(
                  (session) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: WorkoutHistoryEntryCard(
                      title: workoutText(
                        context,
                        session.splitTitleEn,
                        session.splitTitleAr,
                      ),
                      subtitle:
                          '${workoutText(context, session.dayTitleEn, session.dayTitleAr)} • ${_date(session.startedAt, isArabic)}',
                      status: _statusLabel(context, session),
                      progressLabel:
                          '${session.completedExercises}/${session.totalExercises} ${workoutText(context, 'exercises', 'تمارين')}',
                      progress: session.completionRatio,
                      onTap: () => _openDetails(session),
                      actionLabel:
                          session.status == WorkoutSessionStatus.inProgress
                          ? workoutText(
                              context,
                              'Resume Workout',
                              'استكمال التمرين',
                            )
                          : null,
                      onAction:
                          session.status == WorkoutSessionStatus.inProgress
                          ? () => _resumeSession(session)
                          : null,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(
            Icons.cloud_off_rounded,
            color: WorkoutColors.muted,
            size: 42,
          ),
          const SizedBox(height: 12),
          Text(
            workoutText(
              context,
              'Could not load workout history.',
              'تعذر تحميل سجل التمارين.',
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(color: WorkoutColors.text),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: onRetry,
            child: Text(workoutText(context, 'Try again', 'حاول مرة أخرى')),
          ),
        ],
      ),
    ),
  );
}
