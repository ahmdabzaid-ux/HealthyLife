import 'package:shared_preferences/shared_preferences.dart';

import 'account_scope.dart';

/// Saves the split explicitly selected by the user. No split is selected by default.
class WorkoutPlanSelectionRepository {
  static String get _selectedSplitKey =>
      AccountScope.key('healthylife.workouts.selected_split.v1');

  Future<String?> getSelectedSplitId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_selectedSplitKey);
  }

  Future<void> selectSplit(String splitId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_selectedSplitKey, splitId);
  }
}
