import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/cardio_session.dart';
import 'package:healthylife/models/workout_session.dart';
import 'package:healthylife/services/local_cardio_session_repository.dart';
import 'package:healthylife/services/local_workout_goal_repository.dart';
import 'package:healthylife/services/local_workout_history_repository.dart';
import 'package:healthylife/services/profile_store.dart';
import 'package:healthylife/services/storage/data_integrity.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The on-device stores that sit behind the screens: workout history, cardio
/// history, the weekly target, the onboarding flag and the data-integrity log.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    SecureStore.instance = InMemorySecureStore();
    PrefsCache.clear();
  });

  WorkoutSession workout(String id, {DateTime? startedAt}) => WorkoutSession(
    id: id,
    splitId: 'bro_split',
    splitTitleEn: 'Bro Split',
    splitTitleAr: 'برو سبليت',
    dayTitleEn: 'Push',
    dayTitleAr: 'دفع',
    startedAt: startedAt ?? DateTime(2026, 12, 10, 9),
    status: WorkoutSessionStatus.completed,
    exercises: const <WorkoutSessionExercise>[
      WorkoutSessionExercise(
        id: 'e1',
        nameEn: 'Bench press',
        nameAr: 'بنش برس',
        muscleEn: 'Chest',
        muscleAr: 'صدر',
        equipmentEn: 'Barbell',
        equipmentAr: 'بار',
        sets: 3,
        reps: '10',
        restSeconds: 60,
        isCompleted: true,
      ),
    ],
  );

  CardioSession cardio(String id, {DateTime? recordedAt}) => CardioSession(
    id: id,
    activityId: 'walk',
    activityTitleEn: 'Brisk walk',
    activityTitleAr: 'مشي سريع',
    minutes: 30,
    recordedAt: recordedAt ?? DateTime(2026, 12, 10, 18),
    met: 3.5,
  );

  group('workout history', () {
    test('a session is saved and read back', () async {
      final LocalWorkoutHistoryRepository repository =
          LocalWorkoutHistoryRepository();

      await repository.saveSession(workout('a'));
      final List<WorkoutSession> sessions = await repository.getSessions();

      expect(sessions.length, 1);
      expect(sessions.single.id, 'a');
      expect(sessions.single.exercises.single.nameEn, 'Bench press');
    });

    test('a session is found by its id, and a missing id gives null', () async {
      final LocalWorkoutHistoryRepository repository =
          LocalWorkoutHistoryRepository();
      await repository.saveSession(workout('a'));

      expect((await repository.getSessionById('a'))!.id, 'a');
      expect(await repository.getSessionById('missing'), isNull);
    });

    test('saving the same id twice replaces it', () async {
      final LocalWorkoutHistoryRepository repository =
          LocalWorkoutHistoryRepository();
      await repository.saveSession(workout('a'));
      await repository.saveSession(workout('a'));

      expect((await repository.getSessions()).length, 1);
    });

    test('a session can be deleted, and an unknown id does nothing', () async {
      final LocalWorkoutHistoryRepository repository =
          LocalWorkoutHistoryRepository();
      await repository.saveSession(workout('a'));

      await repository.deleteSession('missing');
      expect((await repository.getSessions()).length, 1);

      await repository.deleteSession('a');
      expect(await repository.getSessions(), isEmpty);
    });

    test('sessions come back newest first', () async {
      final LocalWorkoutHistoryRepository repository =
          LocalWorkoutHistoryRepository();
      await repository.saveSession(
        workout('old', startedAt: DateTime(2026, 12, 1, 9)),
      );
      await repository.saveSession(
        workout('new', startedAt: DateTime(2026, 12, 10, 9)),
      );

      final List<WorkoutSession> sessions = await repository.getSessions();

      expect(sessions.first.id, 'new');
      expect(sessions.last.id, 'old');
    });
  });

  group('cardio history', () {
    test('a session is saved and read back', () async {
      final LocalCardioSessionRepository repository =
          LocalCardioSessionRepository();

      await repository.saveSession(cardio('c1'));
      final List<CardioSession> sessions = await repository.getSessions();

      expect(sessions.single.id, 'c1');
      expect(sessions.single.minutes, 30);
    });

    test('saving the same id twice replaces it', () async {
      final LocalCardioSessionRepository repository =
          LocalCardioSessionRepository();
      await repository.saveSession(cardio('c1'));
      await repository.saveSession(cardio('c1'));

      expect((await repository.getSessions()).length, 1);
    });

    test('a session can be deleted', () async {
      final LocalCardioSessionRepository repository =
          LocalCardioSessionRepository();
      await repository.saveSession(cardio('c1'));

      await repository.deleteSession('c1');

      expect(await repository.getSessions(), isEmpty);
    });
  });

  group('the weekly workout target', () {
    test('the default target is used until one is saved', () async {
      final LocalWorkoutGoalRepository repository =
          LocalWorkoutGoalRepository();

      final int target = await repository.getWeeklyTarget();

      expect(target, greaterThan(0));
      expect(await repository.hasCustomWeeklyTarget(), isFalse);
    });

    test('a saved target is used and counts as custom', () async {
      final LocalWorkoutGoalRepository repository =
          LocalWorkoutGoalRepository();

      await repository.setWeeklyTarget(5);

      expect(await repository.getWeeklyTarget(), 5);
      expect(await repository.hasCustomWeeklyTarget(), isTrue);
    });

    test('clearing the target goes back to the default', () async {
      final LocalWorkoutGoalRepository repository =
          LocalWorkoutGoalRepository();
      await repository.setWeeklyTarget(5);

      await repository.setWeeklyTarget(null);

      expect(await repository.hasCustomWeeklyTarget(), isFalse);
      expect(await repository.getWeeklyTarget(), greaterThan(0));
    });
  });

  group('the onboarding flag', () {
    test('a fresh install is not complete', () async {
      expect(await ProfileStore.isComplete(), isFalse);
    });

    test('the flag is remembered once it is set', () async {
      await ProfileStore.setComplete(true);

      expect(await ProfileStore.isComplete(), isTrue);
    });
  });

  group('the data-integrity log', () {
    test('a recovered problem is kept in the history but not queued', () {
      final DataIntegrity integrity = DataIntegrity();

      integrity.report(
        const DataIssue(area: 'Water', recovered: true, cause: 'restored'),
      );

      expect(integrity.history.length, 1);
      expect(integrity.hasPending, isFalse);
      expect(integrity.next, isNull);
    });

    test('a lost problem waits for the user and dismisses one at a time', () {
      final DataIntegrity integrity = DataIntegrity();
      int notified = 0;
      integrity.addListener(() => notified++);

      integrity.report(const DataIssue(area: 'Sleep', recovered: false));
      integrity.report(const DataIssue(area: 'Water', recovered: false));

      expect(integrity.hasPending, isTrue);
      expect(integrity.next!.area, 'Sleep');
      expect(notified, 2);

      integrity.dismiss();
      expect(integrity.next!.area, 'Water');

      integrity.dismiss();
      expect(integrity.hasPending, isFalse);
      integrity.dismiss();
      expect(integrity.next, isNull);
    });

    test('clear forgets everything', () {
      final DataIntegrity integrity = DataIntegrity();
      integrity.report(const DataIssue(area: 'Sleep', recovered: false));

      integrity.clear();

      expect(integrity.hasPending, isFalse);
      expect(integrity.history, isEmpty);
    });

    test('an issue prints its fields', () {
      const DataIssue issue = DataIssue(
        area: 'Water',
        recovered: false,
        cause: 'bad json',
      );

      expect(issue.toString(), contains('Water'));
      expect(issue.toString(), contains('bad json'));
    });
  });
}
