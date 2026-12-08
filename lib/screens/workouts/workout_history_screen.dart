import 'package:flutter/material.dart';

import '../../models/workout_session.dart';
import '../../services/cardio_workout_history_repository.dart';
import '../../services/workout_history_repository.dart';
import 'workout_active_screen.dart';
import 'workout_session_details_screen.dart';
import 'workout_ui.dart';
import '../common/app_format.dart';
import '../../app/app_palette.dart';
import '../../widgets/app_page_header.dart';

class WorkoutHistoryScreen extends StatefulWidget {
  const WorkoutHistoryScreen({super.key, this.repository});

  final WorkoutHistoryRepository? repository;

  @override
  State<WorkoutHistoryScreen> createState() => _WorkoutHistoryScreenState();
}

/// Which stretch of history the screen shows.
enum HistoryPeriod { all, month, year }

class _WorkoutHistoryScreenState extends State<WorkoutHistoryScreen> {
  late final WorkoutHistoryRepository _repository;
  late Future<List<WorkoutSession>> _sessionsFuture;

  /// The whole history by default; the other two narrow it.
  HistoryPeriod _period = HistoryPeriod.all;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? CardioMergedWorkoutHistoryRepository();
    _sessionsFuture = _repository.getSessions();
  }

  Future<void> _refresh() async {
    setState(() => _sessionsFuture = _repository.getSessions());
    await _sessionsFuture;
  }

  Future<void> _openDetails(WorkoutSession session) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WorkoutSessionDetailsScreen(
          session: session,
          repository: _repository,
        ),
      ),
    );
    if (mounted) await _refresh();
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

  bool _isCardio(WorkoutSession session) => session.splitId == 'cardio';

  /// "25 min · 180 kcal" for a cardio row, with the calories only when the
  /// session recorded them.
  String _cardioSummary(BuildContext context, WorkoutSession session) {
    final DateTime end = session.finishedAt ?? session.startedAt;
    final int minutes = end.difference(session.startedAt).inMinutes;
    final List<String> parts = <String>[
      if (minutes > 0) workoutMinutesLabel(context, minutes),
      if (session.calories != null)
        workoutText(
          context,
          '${session.calories} kcal',
          '${session.calories} سعرة',
        ),
    ];
    return parts.isEmpty
        ? workoutText(context, 'Cardio session', 'جلسة كارديو')
        : parts.join(' · ');
  }

  /// True when [session] falls inside the selected period.
  bool _inPeriod(WorkoutSession session, DateTime now) {
    final DateTime started = session.startedAt;
    switch (_period) {
      case HistoryPeriod.all:
        return true;
      case HistoryPeriod.month:
        return started.year == now.year && started.month == now.month;
      case HistoryPeriod.year:
        return started.year == now.year;
    }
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
    watchAppPalette(context);

    return Scaffold(
      backgroundColor: WorkoutColors.background,
      appBar: AppPageHeader(
        title: workoutText(context, 'Workout History', 'سجل التمارين'),
      ),
      body: FutureBuilder<List<WorkoutSession>>(
        future: _sessionsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(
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
                  child: Icon(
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
                    'لا يوجد سجل للتمارين بعد',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: WorkoutColors.text,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  workoutText(
                    context,
                    'Your saved workout sessions will appear here. In-progress workouts can be resumed.',
                    'جلساتك المحفوظة ستظهر هنا، ويمكنك استكمال التمارين قيد التنفيذ.',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: WorkoutColors.muted,
                    fontSize: 13,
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

          final DateTime now = DateTime.now();
          final List<WorkoutSession> shown = sessions
              .where((session) => _inPeriod(session, now))
              .toList();

          return RefreshIndicator(
            color: WorkoutColors.primary,
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: <Widget>[
                _PeriodChips(
                  period: _period,
                  onChanged: (period) => setState(() => _period = period),
                ),
                const SizedBox(height: 12),
                WorkoutGlassCard(
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.insights_rounded,
                        color: WorkoutColors.primary,
                        size: 25,
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Text(
                          workoutSessionCountLabel(context, shown.length),
                          style: TextStyle(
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
                if (shown.isEmpty)
                  WorkoutGlassCard(
                    child: Text(
                      workoutText(
                        context,
                        'Nothing in this period. Switch to All to see everything.',
                        'لا يوجد شيء في هذه الفترة. اختر الكل لترى السجل كاملاً.',
                      ),
                      style: TextStyle(
                        color: WorkoutColors.muted,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ),
                ...shown.map(
                  (session) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: WorkoutHistoryEntryCard(
                      icon: session.splitId == 'cardio'
                          ? Icons.directions_run_rounded
                          : Icons.fitness_center_rounded,
                      title: workoutText(
                        context,
                        session.splitTitleEn,
                        session.splitTitleAr,
                      ),
                      subtitle:
                          '${workoutText(context, session.dayTitleEn, session.dayTitleAr)} • '
                          '${workoutLocalizedDate(context, session.startedAt)}',
                      status: _statusLabel(context, session),
                      // Cardio has no exercises to complete, so the row shows
                      // how long it lasted instead of a progress bar.
                      progressLabel: _isCardio(session)
                          ? _cardioSummary(context, session)
                          : workoutExerciseProgressLabel(
                              context,
                              session.completedExercises,
                              session.totalExercises,
                            ),
                      progress: _isCardio(session)
                          ? null
                          : session.completionRatio,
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

class _PeriodChips extends StatelessWidget {
  const _PeriodChips({required this.period, required this.onChanged});

  final HistoryPeriod period;
  final ValueChanged<HistoryPeriod> onChanged;

  @override
  Widget build(BuildContext context) {
    final labels = <List<String>>[
      <String>['الكل', 'All'],
      <String>['هذا الشهر', 'This month'],
      <String>['هذه السنة', 'This year'],
    ];
    final isArabic = workoutIsArabic(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          for (int i = 0; i < HistoryPeriod.values.length; i++)
            Padding(
              padding: EdgeInsetsDirectional.only(
                end: i == HistoryPeriod.values.length - 1 ? 0 : 8,
              ),
              child: _PeriodChip(
                label: labels[i][isArabic ? 0 : 1],
                active: period == HistoryPeriod.values[i],
                onTap: () => onChanged(HistoryPeriod.values[i]),
              ),
            ),
        ],
      ),
    );
  }
}

class _PeriodChip extends StatelessWidget {
  const _PeriodChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      child: Material(
        color: active ? WorkoutColors.primary : appPalette.surface,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: active ? WorkoutColors.primary : WorkoutColors.border,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: active ? appPalette.onPrimary : WorkoutColors.text,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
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
          Icon(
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
            style: TextStyle(color: WorkoutColors.text),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: onRetry,
            child: Text(appRetryLabel(context)),
          ),
        ],
      ),
    ),
  );
}
