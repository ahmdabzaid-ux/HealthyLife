import '../../models/sleep_record.dart';
import '../local_sleep_repository.dart';
import '../sleep_repository.dart';
import 'api_client.dart';
import 'api_routes.dart';
import 'api_sync.dart';

/// Sleep, saved on the device and mirrored to the backend.
///
/// The device stays the source of truth for reads. Each new night is also
/// posted to `POST /api/Sleep` when someone is signed in.
///
/// What the API cannot take yet, and what therefore stays on the device:
/// - the note written with a night: `LogSleepDto` has no notes field;
/// - edits and deletes: `PUT` and `DELETE /api/Sleep/{id}` need the server's
///   numeric id, which the app does not hold;
/// - the sleep goal: no endpoint at all.
class ServerSleepRepository implements SleepRepository {
  ServerSleepRepository({SleepRepository? local, ApiSync? sync})
    : _local = local ?? LocalSleepRepository(),
      _sync = sync ?? ApiSync.instance;

  final SleepRepository _local;
  final ApiSync _sync;

  /// The API's scale, confirmed by the backend team on 12 December 2026:
  /// 1 Poor, 2 Average, 3 Good, 4 Excellent. The app's own order is the other
  /// way round, so it is reversed onto this one.
  static int qualityValue(SleepQuality quality) => switch (quality) {
    SleepQuality.excellent => 4,
    SleepQuality.good => 3,
    SleepQuality.fair => 2,
    SleepQuality.poor => 1,
  };

  /// `date-span` in the document, which .NET reads as a time of day.
  static String timeOfDay(DateTime value) =>
      '${value.hour.toString().padLeft(2, '0')}:'
      '${value.minute.toString().padLeft(2, '0')}:00';

  @override
  Future<List<SleepRecord>> getRecords() => _local.getRecords();

  @override
  Future<List<SleepRecord>> getRecordsForDate(DateTime sleepDate) =>
      _local.getRecordsForDate(sleepDate);

  @override
  Future<SleepRecord?> getRecordById(String id) => _local.getRecordById(id);

  @override
  Future<SleepRecord> addRecord({
    required DateTime startAt,
    required DateTime wakeUpAt,
    required SleepQuality quality,
    required String notes,
  }) async {
    final SleepRecord record = await _local.addRecord(
      startAt: startAt,
      wakeUpAt: wakeUpAt,
      quality: quality,
      notes: notes,
    );
    await _sync.attempt(
      'sleep.add',
      (ApiClient client) => client.post(
        ApiRoutes.sleep,
        body: <String, Object>{
          'sleepDate': DateTime(
            record.startAt.year,
            record.startAt.month,
            record.startAt.day,
          ).toIso8601String(),
          'bedtime': timeOfDay(record.startAt),
          'wakeTime': timeOfDay(record.wakeUpAt),
          'quality': qualityValue(record.quality),
        },
        authenticated: true,
      ),
    );
    return record;
  }

  @override
  Future<void> updateRecord(SleepRecord record) => _local.updateRecord(record);

  @override
  Future<void> deleteRecord(String id) => _local.deleteRecord(id);

  @override
  Future<int> getSleepGoalMinutes() => _local.getSleepGoalMinutes();

  @override
  Future<bool> hasCustomSleepGoal() => _local.hasCustomSleepGoal();

  @override
  Future<void> saveSleepGoalMinutes(int minutes) =>
      _local.saveSleepGoalMinutes(minutes);
}
