import 'package:shared_preferences/shared_preferences.dart';

import 'account_scope.dart';
import 'workout_goal_repository.dart';

/// Stores the weekly workout target locally, scoped to the signed-in account.
class LocalWorkoutGoalRepository implements WorkoutGoalRepository {
  static String get _key =>
      AccountScope.key('healthylife.workouts.weeklyTarget.v1');

  Future<SharedPreferences> get _prefs async => SharedPreferences.getInstance();

  @override
  Future<int> getWeeklyTarget() async {
    final prefs = await _prefs;
    final saved = prefs.getInt(_key);
    if (saved == null ||
        saved < WorkoutGoalRepository.minWeeklyTarget ||
        saved > WorkoutGoalRepository.maxWeeklyTarget) {
      return WorkoutGoalRepository.defaultWeeklyTarget;
    }
    return saved;
  }

  @override
  Future<bool> hasCustomWeeklyTarget() async {
    final prefs = await _prefs;
    return prefs.containsKey(_key);
  }

  @override
  Future<void> setWeeklyTarget(int? sessions) async {
    final prefs = await _prefs;
    if (sessions == null) {
      await prefs.remove(_key);
      return;
    }
    if (sessions < WorkoutGoalRepository.minWeeklyTarget ||
        sessions > WorkoutGoalRepository.maxWeeklyTarget) {
      throw ArgumentError(
        'Weekly workout target must be between '
        '${WorkoutGoalRepository.minWeeklyTarget} and '
        '${WorkoutGoalRepository.maxWeeklyTarget} sessions.',
      );
    }
    await prefs.setInt(_key, sessions);
  }
}
