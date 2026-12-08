import 'package:shared_preferences/shared_preferences.dart';

import '../account_scope.dart';
import 'steps_snapshot.dart';

/// Keeps today's step count and the daily goal on the device, next to the rest
/// of the account's data.
class StepsStore {
  static String get _goalKey => AccountScope.key('healthylife.steps.goal.v1');
  static String get _dateKey => AccountScope.key('healthylife.steps.date.v1');
  static String get _stepsKey => AccountScope.key('healthylife.steps.count.v1');

  Future<SharedPreferences> get _prefs async => SharedPreferences.getInstance();

  Future<int> goal() async {
    final prefs = await _prefs;
    final saved = prefs.getInt(_goalKey);
    if (saved == null || saved <= 0) return StepsSnapshot.defaultGoal;
    return saved;
  }

  Future<void> setGoal(int goal) async {
    final prefs = await _prefs;
    if (goal <= 0) {
      await prefs.remove(_goalKey);
      return;
    }
    await prefs.setInt(_goalKey, goal);
  }

  /// The stored count, but only when it belongs to today.
  Future<int?> todaySteps(DateTime now) async {
    final prefs = await _prefs;
    if (prefs.getString(_dateKey) != _dayKey(now)) return null;
    return prefs.getInt(_stepsKey);
  }

  Future<void> saveTodaySteps(DateTime now, int steps) async {
    final prefs = await _prefs;
    await prefs.setString(_dateKey, _dayKey(now));
    await prefs.setInt(_stepsKey, steps);
  }

  static String _dayKey(DateTime day) =>
      '${day.year}-${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';
}
