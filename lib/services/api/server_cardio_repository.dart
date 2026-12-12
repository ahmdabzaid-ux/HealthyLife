import '../../models/cardio_session.dart';
import '../app_feedback.dart';
import '../cardio_session_repository.dart';
import '../local_cardio_session_repository.dart';
import 'api_client.dart';
import 'api_routes.dart';
import 'api_sync.dart';

/// Cardio, saved on the device and mirrored to the backend.
///
/// The API keeps one row per user per day holding only the total minutes, so
/// after any change the day's total is worked out from the device and sent:
/// `PUT /api/Cardio/today` to set it, `DELETE /api/Cardio/today` when the day
/// is back to nothing. That matches the upsert the backend describes and needs
/// no id of its own.
///
/// What stays on the device: the activity type, the distance, the calories and
/// the whole history. `LogCardioDto` carries minutes only, and there is no
/// endpoint for a day other than today.
class ServerCardioRepository implements CardioSessionRepository {
  ServerCardioRepository({CardioSessionRepository? local, ApiSync? sync})
    : _local = local ?? LocalCardioSessionRepository(),
      _sync = sync ?? ApiSync.instance;

  /// The range `LogCardioDto` accepts.
  static const int minMinutes = 5;
  static const int maxMinutes = 300;

  final CardioSessionRepository _local;
  final ApiSync _sync;

  @override
  Future<List<CardioSession>> getSessions() => _local.getSessions();

  @override
  Future<void> saveSession(CardioSession session) async {
    await _local.saveSession(session);
    // The API has one row for today only. A session logged for another day
    // stays on the device instead of overwriting today's row with it.
    final DateTime now = DateTime.now();
    if (!_sameDay(session.recordedAt, now)) {
      AppLog.warn(
        'lib/services/api/server_cardio_repository.dart',
        'session for another day, kept on the device',
      );
      return;
    }
    await _pushToday(now);
  }

  @override
  Future<void> deleteSession(String id) async {
    await _local.deleteSession(id);
    await _pushToday(DateTime.now());
  }

  /// Sends the day's total, whatever it is now.
  Future<void> _pushToday(DateTime day) async {
    final int total = await totalMinutesFor(day);
    if (total == 0) {
      await _sync.attempt(
        'cardio.clear',
        (ApiClient client) =>
            client.delete(ApiRoutes.cardioToday, authenticated: true),
      );
      return;
    }
    if (total < minMinutes || total > maxMinutes) {
      // Below the minimum the API refuses the row; above the maximum it would
      // need a number the app never asked for. The device keeps the truth.
      AppLog.warn(
        'lib/services/api/server_cardio_repository.dart',
        'day total outside the API range, kept on the device',
      );
      return;
    }
    await _sync.attempt(
      'cardio.save',
      (ApiClient client) => client.put(
        ApiRoutes.cardioToday,
        body: <String, int>{'durationMinutes': total},
        authenticated: true,
      ),
    );
  }

  /// Every cardio minute the device holds for [day].
  Future<int> totalMinutesFor(DateTime day) async {
    final List<CardioSession> sessions = await _local.getSessions();
    int total = 0;
    for (final CardioSession session in sessions) {
      if (_sameDay(session.recordedAt, day)) total += session.minutes;
    }
    return total;
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
