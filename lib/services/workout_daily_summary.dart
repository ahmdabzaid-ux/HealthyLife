import '../models/workout_session.dart';

/// The numbers shown under "Today's Summary" and on the home dashboard.
///
/// Both places read the same sessions, so they always agree.
class WorkoutDailySummary {
  const WorkoutDailySummary({
    required this.workouts,
    required this.minutes,
    required this.exercises,
  });

  static const WorkoutDailySummary empty = WorkoutDailySummary(
    workouts: 0,
    minutes: 0,
    exercises: 0,
  );

  /// Sessions started today, including one that is still in progress.
  final int workouts;

  /// Minutes spent training today. A session still in progress counts up to now.
  final int minutes;

  /// Exercises checked off today.
  final int exercises;

  bool get hasWorkout => workouts > 0;

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static WorkoutDailySummary fromSessions(
    List<WorkoutSession> sessions, {
    DateTime? now,
  }) {
    final DateTime today = now ?? DateTime.now();
    int workouts = 0;
    int minutes = 0;
    int exercises = 0;

    for (final WorkoutSession session in sessions) {
      if (!isSameDay(session.startedAt, today)) continue;
      workouts += 1;
      exercises += session.completedExercises;
      final DateTime end = session.finishedAt ?? today;
      final int sessionMinutes = end.difference(session.startedAt).inMinutes;
      if (sessionMinutes > 0) minutes += sessionMinutes;
    }

    return WorkoutDailySummary(
      workouts: workouts,
      minutes: minutes,
      exercises: exercises,
    );
  }
}
