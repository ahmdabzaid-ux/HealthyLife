import '../models/workout_session.dart';
import '../screens/workouts/cardio_math.dart';
import 'cardio_session_repository.dart';
import 'local_cardio_session_repository.dart';
import 'local_workout_history_repository.dart';
import 'workout_history_repository.dart';

/// The workout history the rest of the app reads: strength sessions and cardio
/// sessions as one list.
///
/// A saved cardio session counts as a workout session, so the analytics page,
/// the goals card, the monthly report and the insights all see it without
/// knowing cardio exists. Writes still go to the two stores they belong to.
class CardioMergedWorkoutHistoryRepository implements WorkoutHistoryRepository {
  CardioMergedWorkoutHistoryRepository({
    WorkoutHistoryRepository? workouts,
    CardioSessionRepository? cardio,
  }) : _workouts = workouts ?? LocalWorkoutHistoryRepository(),
       _cardio = cardio ?? LocalCardioSessionRepository();

  final WorkoutHistoryRepository _workouts;
  final CardioSessionRepository _cardio;

  @override
  Future<List<WorkoutSession>> getSessions() async {
    final results = await Future.wait(<Future<List<dynamic>>>[
      _workouts.getSessions(),
      _cardio.getSessions(),
    ]);
    final workouts = results[0].cast<WorkoutSession>();
    final cardio = results[1].cast<dynamic>();
    return mergeCardioIntoWorkouts(
      workouts: workouts,
      cardio: cardio.cast(),
    );
  }

  @override
  Future<WorkoutSession?> getSessionById(String id) async {
    final sessions = await getSessions();
    for (final session in sessions) {
      if (session.id == id) return session;
    }
    return null;
  }

  @override
  Future<void> saveSession(WorkoutSession session) =>
      _workouts.saveSession(session);

  @override
  Future<void> deleteSession(String id) => _workouts.deleteSession(id);
}
