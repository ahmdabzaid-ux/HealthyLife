import '../../models/weight_entry.dart';
import '../app_feedback.dart';
import '../local_weight_repository.dart';
import '../weight_repository.dart';
import 'api_client.dart';
import 'api_routes.dart';
import 'api_sync.dart';

/// Body weight, saved on the device and mirrored to the backend.
///
/// Each new measurement is also posted to `POST /api/weight` when someone is
/// signed in. The device stays the source of truth for the graph, the history
/// and the target weight.
///
/// What the API cannot take yet: edits and deletes (there is no endpoint, and
/// `POST /api/weight` is the only weight operation the document lists), the
/// target weight, and the day a measurement belongs to (`LogWeightDto` carries
/// the kilograms only).
class ServerWeightRepository implements WeightRepository {
  ServerWeightRepository({WeightRepository? local, ApiSync? sync})
    : _local = local ?? LocalWeightRepository(),
      _sync = sync ?? ApiSync.instance;

  /// The range `LogWeightDto` accepts.
  static const double minWeightKg = 30;
  static const double maxWeightKg = 300;

  final WeightRepository _local;
  final ApiSync _sync;

  @override
  Future<List<WeightEntry>> getEntries() => _local.getEntries();

  @override
  Future<WeightEntry> addEntry({
    required double weightKg,
    required DateTime recordedAt,
  }) async {
    final WeightEntry entry = await _local.addEntry(
      weightKg: weightKg,
      recordedAt: recordedAt,
    );
    if (weightKg < minWeightKg || weightKg > maxWeightKg) {
      AppLog.warn(
        'lib/services/api/server_weight_repository.dart',
        'weight outside the API range, kept on the device',
      );
      return entry;
    }
    await _sync.attempt(
      'weight.add',
      (ApiClient client) => client.post(
        ApiRoutes.weight,
        body: <String, double>{'weightKg': weightKg},
        authenticated: true,
      ),
    );
    return entry;
  }

  @override
  Future<void> updateEntry(WeightEntry entry) => _local.updateEntry(entry);

  @override
  Future<void> deleteEntry(String id) => _local.deleteEntry(id);

  @override
  Future<double?> getTargetWeightKg() => _local.getTargetWeightKg();

  @override
  Future<void> setTargetWeightKg(double? targetKg) =>
      _local.setTargetWeightKg(targetKg);
}
