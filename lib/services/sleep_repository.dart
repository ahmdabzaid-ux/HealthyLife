import '../models/sleep_record.dart';

/// Data boundary for the Sleep module.
///
/// The backend contract (see `services/api/api_routes.dart`):
/// - `GET    /sleep/today`  -> the records whose wake-up falls on today
/// - `GET    /sleep/weekly` -> the last seven days
/// - `POST   /sleep` `{startAt, wakeUpAt, quality, notes}`
/// - `DELETE /sleep/{id}`
///
/// The UI depends on this interface, so a backend implementation can replace
/// the local SharedPreferences implementation without changing the screens.
abstract class SleepRepository {
  Future<List<SleepRecord>> getRecords();
  Future<List<SleepRecord>> getRecordsForDate(DateTime sleepDate);
  Future<SleepRecord?> getRecordById(String id);

  Future<SleepRecord> addRecord({
    required DateTime startAt,
    required DateTime wakeUpAt,
    required SleepQuality quality,
    required String notes,
  });

  Future<void> updateRecord(SleepRecord record);
  Future<void> deleteRecord(String id);

  /// Returns the user's target in minutes. A new installation defaults to 8h.
  Future<int> getSleepGoalMinutes();

  /// True after the user has explicitly saved a custom target.
  Future<bool> hasCustomSleepGoal();

  /// Persists a custom target between 1 and 24 hours.
  Future<void> saveSleepGoalMinutes(int minutes);
}
