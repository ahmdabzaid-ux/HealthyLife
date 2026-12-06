import '../models/water_entry.dart';

/// Data boundary for the Water module.
///
/// The backend contract (see `services/api/api_routes.dart`):
/// - `GET  /water/today`  -> `{consumedMl, goalMl, entries}`
/// - `GET  /water/weekly` -> the last seven days
/// - `POST /water` `{amountMl, dateTime}`
/// - `DELETE /water/{id}`
///
/// Replace the local implementation with an API-backed one when the team
/// backend is ready; screens should continue using this interface.
abstract class WaterRepository {
  Future<List<WaterEntry>> getEntries();

  /// The goal in force today.
  Future<int?> getDailyGoalMl();

  /// The goal that was in force on [date]. Null when no goal had been set yet,
  /// so a goal added today never rewrites the past.
  Future<int?> getDailyGoalMlFor(DateTime date);

  /// Sets the goal from [effectiveFrom] (today by default) onwards. A null or
  /// non-positive [goalMl] clears the goal entirely.
  Future<void> setDailyGoalMl(int? goalMl, {DateTime? effectiveFrom});

  Future<WaterEntry> addEntry({
    required int amountMl,
    required DateTime dateTime,
  });
  Future<void> updateEntry(WaterEntry entry);
  Future<void> deleteEntry(String id);

  Future<List<int>> getQuickAddAmountsMl();
  Future<void> setQuickAddAmountsMl(List<int> amountsMl);

  Future<bool> getRemindersEnabled();
  Future<void> setRemindersEnabled(bool enabled);
  Future<List<String>> getReminderTimes();
  Future<void> setReminderTimes(List<String> times);
}
