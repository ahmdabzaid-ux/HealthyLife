import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/bro_split_plan.dart';
import 'package:healthylife/models/cardio_session.dart';
import 'package:healthylife/models/workout_session.dart';

/// The session and plan models: the numbers they derive, and the round trip
/// through JSON that the on-device store uses.
void main() {
  WorkoutSessionExercise exercise({
    String id = 'e1',
    bool isCompleted = false,
    int sets = 3,
  }) => WorkoutSessionExercise(
    id: id,
    nameEn: 'Bench press',
    nameAr: 'بنش برس',
    muscleEn: 'Chest',
    muscleAr: 'صدر',
    equipmentEn: 'Barbell',
    equipmentAr: 'بار',
    sets: sets,
    reps: '10',
    restSeconds: 60,
    isCompleted: isCompleted,
  );

  WorkoutSession session({
    List<WorkoutSessionExercise>? exercises,
    WorkoutSessionStatus status = WorkoutSessionStatus.inProgress,
    DateTime? finishedAt,
  }) => WorkoutSession(
    id: 's1',
    splitId: 'bro_split',
    splitTitleEn: 'Bro Split',
    splitTitleAr: 'برو سبليت',
    dayTitleEn: 'Push',
    dayTitleAr: 'دفع',
    startedAt: DateTime(2026, 12, 11, 9),
    finishedAt: finishedAt,
    status: status,
    exercises:
        exercises ??
        <WorkoutSessionExercise>[exercise(), exercise(id: 'e2', sets: 4)],
  );

  group('a workout session', () {
    test('counts the exercises that are done', () {
      final WorkoutSession value = session(
        exercises: <WorkoutSessionExercise>[
          exercise(isCompleted: true),
          exercise(id: 'e2'),
          exercise(id: 'e3', isCompleted: true),
        ],
      );

      expect(value.completedExercises, 2);
      expect(value.totalExercises, 3);
      expect(value.completionRatio, closeTo(2 / 3, 0.0001));
    });

    test('a session with no exercises has a zero ratio, not a crash', () {
      final WorkoutSession value = session(
        exercises: const <WorkoutSessionExercise>[],
      );

      expect(value.totalExercises, 0);
      expect(value.completionRatio, 0);
    });

    test('copyWith changes only what it is given', () {
      final WorkoutSession value = session(finishedAt: DateTime(2026, 12, 11, 10));

      final WorkoutSession updated = value.copyWith(
        status: WorkoutSessionStatus.completed,
      );

      expect(updated.status, WorkoutSessionStatus.completed);
      expect(updated.finishedAt, value.finishedAt);
      expect(updated.exercises.length, value.exercises.length);
      expect(updated.id, value.id);
    });

    test('copyWith can clear the finish time', () {
      final WorkoutSession value = session(finishedAt: DateTime(2026, 12, 11, 10));

      final WorkoutSession reopened = value.copyWith(clearFinishedAt: true);

      expect(reopened.finishedAt, isNull);
    });

    test('a session survives the trip through JSON', () {
      final WorkoutSession value = session(
        status: WorkoutSessionStatus.partiallyCompleted,
        finishedAt: DateTime(2026, 12, 11, 10, 30),
      );

      final WorkoutSession back = WorkoutSession.fromJson(value.toJson());

      expect(back.id, value.id);
      expect(back.splitId, value.splitId);
      expect(back.status, value.status);
      expect(back.startedAt, value.startedAt);
      expect(back.finishedAt, value.finishedAt);
      expect(back.exercises.length, value.exercises.length);
      expect(back.exercises.first.nameEn, 'Bench press');
      expect(back.exercises.last.sets, 4);
    });

    test('an empty map reads back as an empty session, not a crash', () {
      final WorkoutSession back = WorkoutSession.fromJson(
        <String, dynamic>{},
      );

      expect(back.id, '');
      expect(back.exercises, isEmpty);
      expect(back.totalExercises, 0);
    });

    test('an exercise survives the trip through JSON', () {
      final WorkoutSessionExercise value = exercise(isCompleted: true);

      final WorkoutSessionExercise back = WorkoutSessionExercise.fromJson(
        value.toJson(),
      );

      expect(back.id, value.id);
      expect(back.sets, value.sets);
      expect(back.reps, value.reps);
      expect(back.restSeconds, value.restSeconds);
      expect(back.isCompleted, isTrue);
    });
  });

  group('a cardio session', () {
    CardioSession cardio() => CardioSession(
      id: 'c1',
      activityId: 'walk',
      activityTitleEn: 'Brisk walk',
      activityTitleAr: 'مشي سريع',
      minutes: 30,
      recordedAt: DateTime(2026, 12, 11, 18),
      met: 3.5,
      distanceKm: 2.5,
      calories: 150,
      weightKg: 72,
    );

    test('copyWith changes only what it is given', () {
      final CardioSession value = cardio();

      final CardioSession updated = value.copyWith(minutes: 45, calories: 220);

      expect(updated.minutes, 45);
      expect(updated.calories, 220);
      expect(updated.distanceKm, value.distanceKm);
      expect(updated.met, value.met);
      expect(updated.id, value.id);
    });

    test('copyWith can clear the distance', () {
      final CardioSession value = cardio();

      expect(value.copyWith(clearDistance: true).distanceKm, isNull);
    });

    test('a session survives the trip through JSON', () {
      final CardioSession value = cardio();

      final CardioSession back = CardioSession.fromJson(value.toJson());

      expect(back.id, value.id);
      expect(back.minutes, value.minutes);
      expect(back.recordedAt, value.recordedAt);
      expect(back.met, value.met);
      expect(back.distanceKm, value.distanceKm);
      expect(back.calories, value.calories);
      expect(back.weightKg, value.weightKg);
    });

    test('a broken record falls back to safe values', () {
      final CardioSession back = CardioSession.fromJson(<String, dynamic>{
        'id': 'c2',
        'recordedAt': 'not a date',
      });

      expect(back.id, 'c2');
      expect(back.minutes, 0);
      expect(back.met, 0);
      expect(back.distanceKm, isNull);
      expect(back.recordedAt.millisecondsSinceEpoch, 0);
    });
  });

  group('the bro split plan', () {
    test('it has seven days', () {
      expect(BroSplitPlan.days.length, 7);
    });

    test('the sets of a day are the sets of its exercises', () {
      final BroSplitTrainingDay day = BroSplitPlan.days.firstWhere(
        (BroSplitTrainingDay d) => !d.isRestDay,
      );

      final int expected = day.exercises.fold<int>(
        0,
        (int sum, BroSplitExercise e) => sum + e.sets,
      );
      expect(day.totalSets, expected);
    });

    test('a rest day has no exercises and no sets', () {
      final BroSplitTrainingDay rest = BroSplitPlan.days.firstWhere(
        (BroSplitTrainingDay d) => d.isRestDay,
      );

      expect(rest.exercises, isEmpty);
      expect(rest.totalSets, 0);
    });

    test('every day has a number, a name in both languages and a title', () {
      for (final BroSplitTrainingDay day in BroSplitPlan.days) {
        expect(day.dayNumber, greaterThan(0));
        expect(day.dayEn.trim(), isNotEmpty);
        expect(day.dayAr.trim(), isNotEmpty);
        expect(day.titleEn.trim(), isNotEmpty);
        expect(day.titleAr.trim(), isNotEmpty);
      }
    });
  });
}
