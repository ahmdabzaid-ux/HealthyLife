/// How much history the local stores keep.
///
/// Every repository keeps its records as one JSON string inside
/// SharedPreferences, and SharedPreferences parses the whole file at startup.
/// Without a limit the file only ever grows: a year of daily logging is a few
/// hundred kilobytes that is decoded again on every read. These limits keep the
/// stores bounded. They are deliberately generous, and they are the single
/// place to change if the team wants a different window.
class Retention {
  Retention._();

  /// Daily logs (water, sleep, nutrition) older than this are dropped when the
  /// store is written.
  static const Duration dailyLogs = Duration(days: 730);

  /// Workout history keeps this many of the most recent sessions.
  static const int workoutSessions = 500;

  /// Cardio history keeps this many of the most recent sessions.
  static const int cardioSessions = 500;

  /// True when [when] is still inside the daily-log window.
  static bool keepsDailyLog(DateTime when, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    return when.isAfter(reference.subtract(dailyLogs));
  }
}
