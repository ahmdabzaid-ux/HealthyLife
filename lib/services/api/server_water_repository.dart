import '../../models/water_entry.dart';
import '../app_feedback.dart';
import '../local_water_repository.dart';
import '../water_repository.dart';
import 'api_client.dart';
import 'api_routes.dart';
import 'api_sync.dart';

/// Water, saved on the device and mirrored to the backend.
///
/// The device stays the source of truth for reads, so the module behaves the
/// same offline, on a fresh install and in every existing test. Each new entry
/// is also posted to the API when someone is signed in.
///
/// What the API cannot take yet, and what therefore stays on the device:
/// - the time of an entry: `POST /api/Water` only accepts `amountMl`;
/// - edits: there is no update endpoint;
/// - deletes: `DELETE /api/Water/{id}` needs the server's numeric id, and the
///   app only holds its own id for the entry;
/// - the daily goal and the reminder settings: no endpoint at all.
class ServerWaterRepository implements WaterRepository {
  ServerWaterRepository({WaterRepository? local, ApiSync? sync})
    : _local = local ?? LocalWaterRepository(),
      _sync = sync ?? ApiSync.instance;

  /// The range `AddWaterDto` accepts. An amount outside it is kept on the
  /// device instead of being sent to be rejected.
  static const int minAmountMl = 50;
  static const int maxAmountMl = 2000;

  final WaterRepository _local;
  final ApiSync _sync;

  @override
  Future<List<WaterEntry>> getEntries() => _local.getEntries();

  @override
  Future<int?> getDailyGoalMl() => _local.getDailyGoalMl();

  @override
  Future<int?> getDailyGoalMlFor(DateTime date) => _local.getDailyGoalMlFor(date);

  @override
  Future<void> setDailyGoalMl(int? goalMl, {DateTime? effectiveFrom}) =>
      _local.setDailyGoalMl(goalMl, effectiveFrom: effectiveFrom);

  @override
  Future<WaterEntry> addEntry({
    required int amountMl,
    required DateTime dateTime,
  }) async {
    final WaterEntry entry = await _local.addEntry(
      amountMl: amountMl,
      dateTime: dateTime,
    );
    if (amountMl < minAmountMl || amountMl > maxAmountMl) {
      AppLog.warn(
        'lib/services/api/server_water_repository.dart',
        'entry outside the API range, kept on the device',
      );
      return entry;
    }
    await _sync.attempt(
      'water.add',
      (ApiClient client) => client.post(
        ApiRoutes.water,
        body: <String, int>{'amountMl': amountMl},
        authenticated: true,
      ),
    );
    return entry;
  }

  @override
  Future<void> updateEntry(WaterEntry entry) => _local.updateEntry(entry);

  @override
  Future<void> deleteEntry(String id) => _local.deleteEntry(id);

  @override
  Future<List<int>> getQuickAddAmountsMl() => _local.getQuickAddAmountsMl();

  @override
  Future<void> setQuickAddAmountsMl(List<int> amountsMl) =>
      _local.setQuickAddAmountsMl(amountsMl);

  @override
  Future<bool> getRemindersEnabled() => _local.getRemindersEnabled();

  @override
  Future<void> setRemindersEnabled(bool enabled) =>
      _local.setRemindersEnabled(enabled);

  @override
  Future<List<String>> getReminderTimes() => _local.getReminderTimes();

  @override
  Future<void> setReminderTimes(List<String> times) =>
      _local.setReminderTimes(times);
}
