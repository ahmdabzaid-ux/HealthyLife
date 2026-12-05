import '../models/workout_session.dart';

abstract class WorkoutHistoryRepository {
  Future<List<WorkoutSession>> getSessions();
  Future<WorkoutSession?> getSessionById(String id);
  Future<void> saveSession(WorkoutSession session);
  Future<void> deleteSession(String id);
}
