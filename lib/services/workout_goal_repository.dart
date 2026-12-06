/// The user's weekly workout target.
///
/// The Workouts module records sessions but never asked how many the user wants
/// in a week, so Progress stores that number here. It is a single account-scoped
/// setting: changing it today changes the target, not last week's sessions.
abstract class WorkoutGoalRepository {
  /// The target in sessions per week. Falls back to [defaultWeeklyTarget] when
  /// the user has not picked one.
  Future<int> getWeeklyTarget();

  /// True once the user has saved a target of their own.
  Future<bool> hasCustomWeeklyTarget();

  /// Saves a target between [minWeeklyTarget] and [maxWeeklyTarget], or clears
  /// it back to the default when [sessions] is null.
  Future<void> setWeeklyTarget(int? sessions);

  static const int defaultWeeklyTarget = 3;
  static const int minWeeklyTarget = 1;
  static const int maxWeeklyTarget = 14;
}
