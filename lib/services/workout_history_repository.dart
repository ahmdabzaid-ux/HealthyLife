import '../models/workout_session.dart';

/// Data boundary for workout history.
///
/// The backend contract (see `services/api/api_routes.dart`) treats cardio
/// sessions as their own resource:
/// - `GET    /cardio/today`, `GET /cardio/weekly`
/// - `POST   /cardio` `{activityId, startedAt, finishedAt, minutes, calories,
///   notes}`
/// - `DELETE /cardio/{id}`
abstract class WorkoutHistoryRepository {
  Future<List<WorkoutSession>> getSessions();
  Future<WorkoutSession?> getSessionById(String id);
  Future<void> saveSession(WorkoutSession session);
  Future<void> deleteSession(String id);
}
