import '../models/water_entry.dart';

/// Data boundary for the Water module.
/// Replace the local implementation with an API-backed implementation when
/// the team backend is ready; screens should continue using this interface.
abstract class WaterRepository {
  Future<List<WaterEntry>> getEntries();
  Future<int?> getDailyGoalMl();
  Future<void> setDailyGoalMl(int? goalMl);

  Future<WaterEntry> addEntry({required int amountMl, required DateTime dateTime});
  Future<void> updateEntry(WaterEntry entry);
  Future<void> deleteEntry(String id);

  Future<List<int>> getQuickAddAmountsMl();
  Future<void> setQuickAddAmountsMl(List<int> amountsMl);

  Future<bool> getRemindersEnabled();
  Future<void> setRemindersEnabled(bool enabled);
  Future<List<String>> getReminderTimes();
  Future<void> setReminderTimes(List<String> times);
}
