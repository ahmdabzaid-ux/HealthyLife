import '../models/cardio_session.dart';

/// Data boundary for cardio sessions.
///
/// The backend contract (see `services/api/api_routes.dart`) already describes
/// this resource as `/cardio`, so a server implementation can replace the local
/// one without touching the screens. The local store is what runs today.
abstract class CardioSessionRepository {
  /// Newest day first.
  Future<List<CardioSession>> getSessions();

  Future<void> saveSession(CardioSession session);

  Future<void> deleteSession(String id);
}
