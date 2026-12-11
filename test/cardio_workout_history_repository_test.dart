import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/cardio_session.dart';
import 'package:healthylife/models/workout_session.dart';
import 'package:healthylife/services/cardio_session_repository.dart';
import 'package:healthylife/services/cardio_workout_history_repository.dart';
import 'package:healthylife/services/workout_history_repository.dart';

class _WorkoutStore implements WorkoutHistoryRepository {
  _WorkoutStore([List<WorkoutSession>? sessions])
    : sessions = <WorkoutSession>[...?sessions];

  List<WorkoutSession> sessions;
  final List<String> deleted = <String>[];

  @override
  Future<List<WorkoutSession>> getSessions() async => sessions;

  @override
  Future<WorkoutSession?> getSessionById(String id) async {
    for (final WorkoutSession session in sessions) {
      if (session.id == id) return session;
    }
    return null;
  }

  @override
  Future<void> saveSession(WorkoutSession session) async =>
      sessions = <WorkoutSession>[...sessions, session];

  @override
  Future<void> deleteSession(String id) async {
    deleted.add(id);
    sessions = sessions.where((session) => session.id != id).toList();
  }
}

class _CardioStore implements CardioSessionRepository {
  _CardioStore([List<CardioSession>? sessions])
    : sessions = <CardioSession>[...?sessions];

  List<CardioSession> sessions;
  final List<String> deleted = <String>[];

  @override
  Future<List<CardioSession>> getSessions() async => sessions;

  @override
  Future<void> saveSession(CardioSession session) async =>
      sessions = <CardioSession>[...sessions, session];

  @override
  Future<void> deleteSession(String id) async {
    deleted.add(id);
    sessions = sessions.where((session) => session.id != id).toList();
  }
}

WorkoutSession _workout(String id, DateTime startedAt) => WorkoutSession(
  id: id,
  splitId: 'bro_split',
  splitTitleEn: 'Bro Split',
  splitTitleAr: 'برو سبليت',
  dayTitleEn: 'Chest Day',
  dayTitleAr: 'تمارين الصدر',
  startedAt: startedAt,
  finishedAt: startedAt.add(const Duration(minutes: 45)),
  status: WorkoutSessionStatus.completed,
  exercises: const <WorkoutSessionExercise>[],
);

CardioSession _cardio(
  String id,
  DateTime recordedAt, {
  int minutes = 30,
  int? calories = 210,
}) => CardioSession(
  id: id,
  activityId: 'running_outdoor',
  activityTitleEn: 'Running',
  activityTitleAr: 'الجري',
  minutes: minutes,
  recordedAt: recordedAt,
  met: 9.8,
  calories: calories,
);

void main() {
  test('both stores are empty, so the history is empty', () async {
    final CardioMergedWorkoutHistoryRepository repository =
        CardioMergedWorkoutHistoryRepository(
          workouts: _WorkoutStore(),
          cardio: _CardioStore(),
        );

    expect(await repository.getSessions(), isEmpty);
  });

  test('strength and cardio come back as one list, newest first', () async {
    final DateTime now = DateTime(2026, 12, 10, 18);
    final CardioMergedWorkoutHistoryRepository repository =
        CardioMergedWorkoutHistoryRepository(
          workouts: _WorkoutStore(<WorkoutSession>[
            _workout('w1', now.subtract(const Duration(hours: 4))),
            _workout('w2', now.subtract(const Duration(hours: 1))),
          ]),
          cardio: _CardioStore(<CardioSession>[
            _cardio('c1', now.subtract(const Duration(hours: 2))),
          ]),
        );

    final List<WorkoutSession> sessions = await repository.getSessions();

    expect(sessions.map((WorkoutSession s) => s.id), <String>[
      'w2',
      'cardio:c1',
      'w1',
    ]);
  });

  test('a cardio session reads as a finished workout session', () async {
    final DateTime recordedAt = DateTime(2026, 12, 10, 7, 30);
    final CardioMergedWorkoutHistoryRepository repository =
        CardioMergedWorkoutHistoryRepository(
          workouts: _WorkoutStore(),
          cardio: _CardioStore(<CardioSession>[
            _cardio('c1', recordedAt, minutes: 25, calories: 180),
          ]),
        );

    final WorkoutSession session = (await repository.getSessions()).single;

    expect(session.id, 'cardio:c1');
    expect(session.splitId, 'cardio');
    expect(session.splitTitleEn, 'Cardio');
    expect(session.splitTitleAr, 'كارديو');
    expect(session.dayTitleEn, 'Running');
    expect(session.dayTitleAr, 'الجري');
    expect(session.startedAt, recordedAt);
    expect(session.finishedAt, recordedAt.add(const Duration(minutes: 25)));
    expect(session.status, WorkoutSessionStatus.completed);
    expect(session.exercises, isEmpty);
    expect(session.calories, 180);
  });

  test('a cardio session with no calorie estimate keeps it null', () async {
    final CardioMergedWorkoutHistoryRepository repository =
        CardioMergedWorkoutHistoryRepository(
          workouts: _WorkoutStore(),
          cardio: _CardioStore(<CardioSession>[
            _cardio('c1', DateTime(2026, 12, 10), calories: null),
          ]),
        );

    expect((await repository.getSessions()).single.calories, isNull);
  });

  test('a session is found by id whichever store it lives in', () async {
    final CardioMergedWorkoutHistoryRepository repository =
        CardioMergedWorkoutHistoryRepository(
          workouts: _WorkoutStore(<WorkoutSession>[
            _workout('w1', DateTime(2026, 12, 9, 20)),
          ]),
          cardio: _CardioStore(<CardioSession>[
            _cardio('c1', DateTime(2026, 12, 10, 8)),
          ]),
        );

    expect((await repository.getSessionById('w1'))?.id, 'w1');
    expect((await repository.getSessionById('cardio:c1'))?.id, 'cardio:c1');
    expect(await repository.getSessionById('missing'), isNull);
  });

  test('saving and deleting a session only touch the workout store', () async {
    final _WorkoutStore workouts = _WorkoutStore();
    final _CardioStore cardio = _CardioStore(<CardioSession>[
      _cardio('c1', DateTime(2026, 12, 10, 8)),
    ]);
    final CardioMergedWorkoutHistoryRepository repository =
        CardioMergedWorkoutHistoryRepository(
          workouts: workouts,
          cardio: cardio,
        );

    await repository.saveSession(_workout('w1', DateTime(2026, 12, 10, 17)));
    expect(workouts.sessions.map((WorkoutSession s) => s.id), <String>['w1']);
    expect(cardio.sessions.map((CardioSession s) => s.id), <String>['c1']);

    await repository.deleteSession('w1');
    expect(workouts.deleted, <String>['w1']);
    expect(cardio.deleted, isEmpty);
  });
}
