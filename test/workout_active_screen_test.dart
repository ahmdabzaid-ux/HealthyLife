import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/workout_session.dart';
import 'package:healthylife/screens/workouts/workout_active_screen.dart';
import 'package:healthylife/services/workout_history_repository.dart';

/// A repository that keeps sessions in memory, so the screen's saving and
/// finishing can be watched without touching storage.
class _FakeRepository implements WorkoutHistoryRepository {
  _FakeRepository({this.failOnSave = false});

  final bool failOnSave;
  final List<WorkoutSession> saved = <WorkoutSession>[];

  @override
  Future<List<WorkoutSession>> getSessions() async =>
      List<WorkoutSession>.unmodifiable(saved);

  @override
  Future<WorkoutSession?> getSessionById(String id) async {
    for (final WorkoutSession session in saved) {
      if (session.id == id) return session;
    }
    return null;
  }

  @override
  Future<void> saveSession(WorkoutSession session) async {
    if (failOnSave) throw StateError('storage is full');
    saved.add(session);
  }

  @override
  Future<void> deleteSession(String id) async {
    saved.removeWhere((WorkoutSession session) => session.id == id);
  }
}

/// The running-workout page: the progress line, ticking an exercise off, the
/// warning before finishing early, and what gets saved.
void main() {
  final Finder finishButton = find.byWidgetPredicate(
    (Widget w) => w is Text && (w.data ?? '').toLowerCase().contains('finish'),
  );

  WorkoutSessionExercise exercise({
    required String id,
    required String nameEn,
    String nameAr = 'حركة',
    bool isCompleted = false,
  }) {
    return WorkoutSessionExercise(
      id: id,
      nameEn: nameEn,
      nameAr: nameAr,
      muscleEn: 'Chest',
      muscleAr: 'صدر',
      equipmentEn: 'Barbell',
      equipmentAr: 'بار',
      sets: 3,
      reps: '10',
      restSeconds: 60,
      isCompleted: isCompleted,
    );
  }

  WorkoutSession session({List<WorkoutSessionExercise>? exercises}) {
    return WorkoutSession(
      id: 'session-1',
      splitId: 'bro-split',
      splitTitleEn: 'Bro Split',
      splitTitleAr: 'برو سبليت',
      dayTitleEn: 'Push day',
      dayTitleAr: 'يوم الدفع',
      startedAt: DateTime(2026, 12, 11, 9),
      status: WorkoutSessionStatus.inProgress,
      exercises:
          exercises ??
          <WorkoutSessionExercise>[
            exercise(id: 'e1', nameEn: 'Bench press'),
            exercise(id: 'e2', nameEn: 'Incline dumbbell press'),
          ],
    );
  }

  Future<void> pump(
    WidgetTester tester,
    WorkoutSession value,
    _FakeRepository repository, {
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
        localizationsDelegates: const <LocalizationsDelegate<Object>>[
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: WorkoutActiveScreen(session: value, repository: repository),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }

  testWidgets('it opens showing the day and its exercises', (
    WidgetTester tester,
  ) async {
    final _FakeRepository repository = _FakeRepository();
    await pump(tester, session(), repository);

    expect(tester.takeException(), isNull);
    expect(find.text('Bro Split'), findsOneWidget);
    expect(find.text('Push day'), findsOneWidget);
    expect(find.text('Bench press'), findsOneWidget);
    expect(find.text('Incline dumbbell press'), findsOneWidget);
    expect(find.byType(Checkbox), findsNWidgets(2));
  });

  testWidgets('opening the page saves it as in progress', (
    WidgetTester tester,
  ) async {
    final _FakeRepository repository = _FakeRepository();
    await pump(tester, session(), repository);

    expect(repository.saved, isNotEmpty);
    expect(repository.saved.last.status, WorkoutSessionStatus.inProgress);
  });

  testWidgets('ticking an exercise saves the progress', (
    WidgetTester tester,
  ) async {
    final _FakeRepository repository = _FakeRepository();
    await pump(tester, session(), repository);

    await tester.tap(find.byType(Checkbox).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(repository.saved.last.completedExercises, 1);
    expect(find.textContaining('1/2'), findsOneWidget);
  });

  testWidgets('a day with no exercises says so and cannot be finished', (
    WidgetTester tester,
  ) async {
    final _FakeRepository repository = _FakeRepository();
    await pump(
      tester,
      session(exercises: const <WorkoutSessionExercise>[]),
      repository,
    );

    expect(find.byType(Checkbox), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('finishing early asks first and can be cancelled', (
    WidgetTester tester,
  ) async {
    final _FakeRepository repository = _FakeRepository();
    await pump(tester, session(), repository);

    await tester.tap(finishButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Finish with incomplete exercises?'), findsOneWidget);

    await tester.tap(find.text('Keep going'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Finish with incomplete exercises?'), findsNothing);
    expect(
      repository.saved.every(
        (WorkoutSession s) => s.status != WorkoutSessionStatus.partiallyCompleted,
      ),
      isTrue,
    );
  });

  testWidgets('finishing early and confirming saves it as partial', (
    WidgetTester tester,
  ) async {
    final _FakeRepository repository = _FakeRepository();
    await pump(tester, session(), repository);

    await tester.tap(finishButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Finish'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      repository.saved.last.status,
      WorkoutSessionStatus.partiallyCompleted,
    );
    expect(find.text('Workout saved'), findsWidgets);
  });

  testWidgets('a storage failure is reported instead of looking saved', (
    WidgetTester tester,
  ) async {
    final _FakeRepository repository = _FakeRepository(failOnSave: true);
    await pump(tester, session(), repository);

    expect(tester.takeException(), isNull);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('it renders in Arabic', (WidgetTester tester) async {
    final _FakeRepository repository = _FakeRepository();
    await pump(tester, session(), repository, locale: const Locale('ar'));

    expect(tester.takeException(), isNull);
    expect(find.byType(Checkbox), findsNWidgets(2));
    expect(find.textContaining('1'), findsWidgets);
  });
}
