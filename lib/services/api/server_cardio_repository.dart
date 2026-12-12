import '../../models/cardio_session.dart';
import '../../models/workout_models.dart';
import '../app_feedback.dart';
import '../cardio_session_repository.dart';
import '../local_cardio_session_repository.dart';
import '../workout_catalog.dart';
import 'api_client.dart';
import 'api_routes.dart';
import 'api_sync.dart';
import 'sync_id_map.dart';

/// Cardio, saved on the device and mirrored to the backend session by session.
///
/// The device stays the source of truth: a session is saved locally first, then
/// sent. `POST /api/Cardio` creates it and the server's id is remembered;
/// `PUT /api/Cardio/{id}` replaces it, so every update sends the whole session
/// and not only what changed; `DELETE /api/Cardio/{id}` removes it.
///
/// The session's activity travels with it: `activityId` names the exercise in
/// the app's catalogue (`walking`, `running`, ...), `activityType` is that
/// exercise's category (indoor, outdoor, bodyweight), and `met` and `weightKg`
/// are the numbers its calories were worked out with, so a session read back
/// later keeps its real activity and its original estimate.
class ServerCardioRepository implements CardioSessionRepository {
  ServerCardioRepository({
    CardioSessionRepository? local,
    ApiSync? sync,
    SyncIdMap? ids,
  }) : _local = local ?? LocalCardioSessionRepository(),
       _syncOverride = sync,
       _idsOverride = ids;

  final CardioSessionRepository _local;
  final ApiSync? _syncOverride;
  final SyncIdMap? _idsOverride;

  ApiSync get _sync => _syncOverride ?? ApiSync.instance;

  /// The category the API wants for an activity in the app's catalogue.
  static String? activityTypeFor(String activityId) {
    for (final CardioActivity activity in WorkoutCatalog.cardioActivities) {
      if (activity.id == activityId) return activity.category.name;
    }
    return null;
  }

  /// The catalogue entry for an activity id, so a session read back from the
  /// server keeps the app's own title for it.
  static CardioActivity? activityById(String activityId) {
    for (final CardioActivity activity in WorkoutCatalog.cardioActivities) {
      if (activity.id == activityId) return activity;
    }
    return null;
  }

  /// The body `CreateCardioSessionDto` accepts, or null when the API could not
  /// describe the session (an activity the app's catalogue does not know, a
  /// duration outside 1-600 minutes, ...).
  static Map<String, Object>? sessionBody(CardioSession session) {
    final String? type = activityTypeFor(session.activityId);
    if (type == null) return null;
    if (session.minutes < 1 || session.minutes > 600) return null;
    final String activityId = session.activityId.trim();
    if (activityId.length > 50) return null;

    final double? distance = session.distanceKm;
    final int? calories = session.calories;
    final double? weight = session.weightKg;
    final double met = session.met;
    return <String, Object>{
      'activityType': type,
      'durationMinutes': session.minutes,
      'performedAt': session.recordedAt.toUtc().toIso8601String(),
      if (activityId.isNotEmpty) 'activityId': activityId,
      if (met > 0 && met <= 100) 'met': met,
      if (distance != null && distance >= 0 && distance <= 500)
        'distanceKm': distance,
      if (calories != null && calories >= 0 && calories <= 20000)
        'calories': calories,
      if (weight != null && weight > 0 && weight <= 500) 'weightKg': weight,
    };
  }

  @override
  Future<List<CardioSession>> getSessions() => _local.getSessions();

  @override
  Future<void> saveSession(CardioSession session) async {
    await _local.saveSession(session);
    final Map<String, Object>? body = sessionBody(session);
    if (body == null) {
      AppLog.warn(
        'lib/services/api/server_cardio_repository.dart',
        'session the API cannot describe, kept on the device',
      );
      return;
    }

    final SyncIdMap ids = await _loadIds();
    final String? serverId = ids.serverId('cardio', session.id);
    if (serverId == null) {
      await _sync.attempt('cardio.create', (ApiClient client) async {
        final ApiResponse response = await client.post(
          ApiRoutes.cardio,
          body: body,
          authenticated: true,
        );
        final Object? data = response.json['data'];
        final Object? id = data is Map ? data['id'] : null;
        if (id != null) {
          ids.link('cardio', '$id', session.id);
          await ids.save();
        }
      });
      return;
    }

    // PUT replaces the whole session, so the full body goes every time.
    final int? id = int.tryParse(serverId);
    if (id == null) return;
    await _sync.attempt(
      'cardio.update',
      (ApiClient client) => client.put(
        ApiRoutes.cardioSession(id),
        body: body,
        authenticated: true,
      ),
    );
  }

  @override
  Future<void> deleteSession(String id) async {
    await _local.deleteSession(id);
    final SyncIdMap ids = await _loadIds();
    final String? serverId = ids.serverId('cardio', id);
    final int? parsed = serverId == null ? null : int.tryParse(serverId);
    if (parsed == null) return;
    await _sync.attempt(
      'cardio.delete',
      (ApiClient client) =>
          client.delete(ApiRoutes.cardioSession(parsed), authenticated: true),
    );
    ids.unlink('cardio', id);
    await ids.save();
  }

  Future<SyncIdMap> _loadIds() async => _idsOverride ?? SyncIdMap.load();
}
