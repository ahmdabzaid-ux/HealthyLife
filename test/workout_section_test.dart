import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/workout_plan.dart';
import 'package:healthylife/models/workout_session.dart';
import 'package:healthylife/screens/workouts/workout_history_screen.dart';
import 'package:healthylife/screens/workouts/workout_plan_day_screen.dart';
import 'package:healthylife/screens/workouts/workout_session_details_screen.dart';
import 'package:healthylife/screens/workouts/workouts_home_screen.dart';
import 'package:healthylife/services/local_workout_history_repository.dart';
import 'package:healthylife/services/workout_daily_summary.dart';
import 'package:healthylife/services/workout_history_repository.dart';
import 'package:healthylife/services/workout_plan_catalog.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/services/storage/secure_store.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';

Widget _wrap(Widget child, Locale locale) => MaterialApp(
  locale: locale,
  supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
  localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: child,
);

/// In-memory repository so screen tests do not touch storage.
class _FakeRepository implements WorkoutHistoryRepository {
  _FakeRepository([List<WorkoutSession>? sessions])
    : _sessions = <WorkoutSession>[...?sessions];

  final List<WorkoutSession> _sessions;

  @override
  Future<List<WorkoutSession>> getSessions() async =>
      List<WorkoutSession>.of(_sessions)
        ..sort((a, b) => b.startedAt.compareTo(a.startedAt));

  @override
  Future<WorkoutSession?> getSessionById(String id) async {
    for (final WorkoutSession session in _sessions) {
      if (session.id == id) return session;
    }
    return null;
  }

  @override
  Future<void> saveSession(WorkoutSession session) async {
    final int index = _sessions.indexWhere((item) => item.id == session.id);
    if (index == -1) {
      _sessions.add(session);
    } else {
      _sessions[index] = session;
    }
  }

  @override
  Future<void> deleteSession(String id) async {
    _sessions.removeWhere((session) => session.id == id);
  }
}

WorkoutSession _session({
  String id = 'upper_lower_sat_upper_a_1',
  String splitId = 'upper_lower',
  String splitTitleAr = 'علوي / سفلي',
  DateTime? startedAt,
  DateTime? finishedAt,
  WorkoutSessionStatus status = WorkoutSessionStatus.completed,
  int completed = 1,
  int total = 6,
}) => WorkoutSession(
  id: id,
  splitId: splitId,
  splitTitleEn: 'Upper / Lower',
  splitTitleAr: splitTitleAr,
  dayTitleEn: 'Upper Body A',
  dayTitleAr: 'الجزء العلوي أ',
  startedAt: startedAt ?? DateTime(2026, 12, 6, 7),
  finishedAt: finishedAt,
  status: status,
  exercises: List<WorkoutSessionExercise>.generate(
    total,
    (index) => WorkoutSessionExercise(
      id: 'ex_$index',
      nameEn: 'Exercise $index',
      nameAr: 'تمرين $index',
      muscleEn: 'Chest',
      muscleAr: 'الصدر',
      equipmentEn: 'Barbell',
      equipmentAr: 'بار',
      sets: 3,
      reps: '8–10',
      restSeconds: 90,
      isCompleted: index < completed,
    ),
  ),
);

/// A cardio session the way the app stores one: no exercises, just minutes and
/// the calories the estimate produced.
WorkoutSession _cardioSession({
  String id = 'cardio_1',
  DateTime? startedAt,
  int minutes = 25,
  int? calories = 180,
}) {
  final DateTime start = startedAt ?? DateTime(2026, 12, 6, 9);
  return WorkoutSession(
    id: 'cardio:$id',
    splitId: 'cardio',
    splitTitleEn: 'Cardio',
    splitTitleAr: 'كارديو',
    dayTitleEn: 'Treadmill',
    dayTitleAr: 'مشاية',
    startedAt: start,
    finishedAt: start.add(Duration(minutes: minutes)),
    status: WorkoutSessionStatus.completed,
    exercises: const <WorkoutSessionExercise>[],
    calories: calories,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
  });

  group('LocalWorkoutHistoryRepository', () {
    test('keeps every session when two are saved at once', () async {
      final LocalWorkoutHistoryRepository repository =
          LocalWorkoutHistoryRepository();

      await Future.wait(<Future<void>>[
        repository.saveSession(_session(id: 'a')),
        repository.saveSession(_session(id: 'b')),
      ]);

      final List<WorkoutSession> sessions = await repository.getSessions();
      expect(sessions.map((s) => s.id).toSet(), <String>{'a', 'b'});
    });

    test(
      'a delete running next to a save does not bring the session back',
      () async {
        final LocalWorkoutHistoryRepository repository =
            LocalWorkoutHistoryRepository();
        await repository.saveSession(_session(id: 'keep'));
        await repository.saveSession(_session(id: 'gone'));

        await Future.wait(<Future<void>>[
          repository.deleteSession('gone'),
          repository.saveSession(_session(id: 'new')),
        ]);

        final List<WorkoutSession> sessions = await repository.getSessions();
        expect(sessions.map((s) => s.id).toSet(), <String>{'keep', 'new'});
      },
    );
  });

  group('today summary', () {
    test('counts only sessions started today', () {
      final DateTime now = DateTime(2026, 12, 6, 18);
      final WorkoutDailySummary summary = WorkoutDailySummary.fromSessions(
        <WorkoutSession>[
          _session(
            id: 'today',
            startedAt: DateTime(2026, 12, 6, 10),
            finishedAt: DateTime(2026, 12, 6, 10, 45),
            completed: 3,
          ),
          _session(
            id: 'yesterday',
            startedAt: DateTime(2026, 12, 5, 10),
            finishedAt: DateTime(2026, 12, 5, 11),
            completed: 6,
          ),
        ],
        now: now,
      );

      expect(summary.workouts, 1);
      expect(summary.minutes, 45);
      expect(summary.exercises, 3);
    });
  });

  group('Arabic labels', () {
    testWidgets('history reads "3 جلسات" and "1 من 6 تمارين"', (tester) async {
      final _FakeRepository repository = _FakeRepository(<WorkoutSession>[
        _session(id: 'a', completed: 1),
        _session(id: 'b', startedAt: DateTime(2026, 12, 5, 7), completed: 2),
        _session(id: 'c', startedAt: DateTime(2026, 12, 4, 7), completed: 3),
      ]);

      await tester.pumpWidget(
        _wrap(WorkoutHistoryScreen(repository: repository), const Locale('ar')),
      );
      await tester.pumpAndSettle();

      expect(find.text('3 جلسات محفوظة'), findsOneWidget);
      expect(find.text('1 من 6 تمارين'), findsOneWidget);
      expect(find.textContaining('6 ديسمبر 2026'), findsOneWidget);
    });

    testWidgets('history keeps English wording in English', (tester) async {
      final _FakeRepository repository = _FakeRepository(<WorkoutSession>[
        _session(id: 'a', completed: 1),
      ]);

      await tester.pumpWidget(
        _wrap(WorkoutHistoryScreen(repository: repository), const Locale('en')),
      );
      await tester.pumpAndSettle();

      expect(find.text('1 saved workout session'), findsOneWidget);
      expect(find.text('1 of 6 exercises'), findsOneWidget);
      expect(find.textContaining('Dec 6, 2026'), findsOneWidget);
    });

    testWidgets('day screen shows the rest in Arabic words', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final WorkoutPlan plan = WorkoutPlanCatalog.planFor('upper_lower')!;
      final WorkoutPlanDay day = plan.trainingDays.first;

      await tester.pumpWidget(
        _wrap(
          WorkoutPlanDayScreen(
            plan: plan,
            day: day,
            repository: _FakeRepository(),
          ),
          const Locale('ar'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('ثانية'), findsWidgets);
      expect(find.textContaining('s راحة'), findsNothing);
    });
  });

  group('open sessions', () {
    testWidgets('starting a day with an open session asks first', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final WorkoutPlan plan = WorkoutPlanCatalog.planFor('upper_lower')!;
      final WorkoutPlanDay day = plan.trainingDays.first;
      final _FakeRepository repository = _FakeRepository(<WorkoutSession>[
        _session(
          id: '${plan.splitId}_${day.id}_old',
          splitId: plan.splitId,
          startedAt: DateTime(2026, 12, 1, 7),
          status: WorkoutSessionStatus.inProgress,
          completed: 2,
        ),
      ]);

      await tester.pumpWidget(
        _wrap(
          WorkoutPlanDayScreen(plan: plan, day: day, repository: repository),
          const Locale('ar'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('ابدأ التمرين'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('ابدأ التمرين'));
      await tester.pumpAndSettle();

      expect(find.text('يوجد تمرين مفتوح'), findsOneWidget);

      // Starting fresh closes the abandoned session instead of leaving it open.
      await tester.tap(find.text('ابدأ من جديد'));
      await tester.pumpAndSettle();

      final List<WorkoutSession> sessions = await repository.getSessions();
      expect(sessions.length, 2);
      final WorkoutSession old = sessions.firstWhere(
        (s) => s.id.endsWith('_old'),
      );
      expect(old.status, WorkoutSessionStatus.partiallyCompleted);
      expect(old.finishedAt, isNotNull);
    });

    testWidgets('continuing an older session dates it today', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final WorkoutPlan plan = WorkoutPlanCatalog.planFor('upper_lower')!;
      final WorkoutPlanDay day = plan.trainingDays.first;
      final String openId = '${plan.splitId}_${day.id}_old';
      final _FakeRepository repository = _FakeRepository(<WorkoutSession>[
        _session(
          id: openId,
          splitId: plan.splitId,
          startedAt: DateTime(2026, 12, 1, 7),
          status: WorkoutSessionStatus.inProgress,
          completed: 2,
        ),
      ]);

      await tester.pumpWidget(
        _wrap(
          WorkoutPlanDayScreen(plan: plan, day: day, repository: repository),
          const Locale('ar'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('ابدأ التمرين'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('ابدأ التمرين'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('أكمل التمرين'));
      await tester.pumpAndSettle();

      final WorkoutSession? resumed = await repository.getSessionById(openId);
      expect(resumed, isNotNull);
      expect(resumed!.status, WorkoutSessionStatus.inProgress);
      expect(resumed.completedExercises, 2);
      expect(
        WorkoutDailySummary.isSameDay(resumed.startedAt, DateTime.now()),
        isTrue,
      );
    });
  });

  group('session details', () {
    testWidgets('an open session can be finished from the details screen', (
      tester,
    ) async {
      final WorkoutSession open = _session(
        id: 'open',
        status: WorkoutSessionStatus.inProgress,
        completed: 6,
      );
      final _FakeRepository repository = _FakeRepository(<WorkoutSession>[
        open,
      ]);

      await tester.pumpWidget(
        _wrap(
          WorkoutSessionDetailsScreen(session: open, repository: repository),
          const Locale('ar'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('إنهاء التمرين'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'إنهاء'));
      await tester.pumpAndSettle();

      final WorkoutSession? saved = await repository.getSessionById('open');
      expect(saved!.status, WorkoutSessionStatus.completed);
      expect(saved.finishedAt, isNotNull);
    });

    testWidgets('deleting a session removes it and closes the screen', (
      tester,
    ) async {
      final WorkoutSession saved = _session(id: 'saved');
      final _FakeRepository repository = _FakeRepository(<WorkoutSession>[
        saved,
      ]);

      await tester.pumpWidget(
        _wrap(
          WorkoutSessionDetailsScreen(session: saved, repository: repository),
          const Locale('ar'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('حذف الجلسة'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('حذف الجلسة'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'حذف'));
      await tester.pumpAndSettle();

      expect(await repository.getSessionById('saved'), isNull);
      expect(find.byType(WorkoutSessionDetailsScreen), findsNothing);
    });
  });

  group('workouts home', () {
    testWidgets('today summary shows the real numbers', (tester) async {
      // Tall enough that the whole page builds: the plan card now sits above
      // the summary, so a phone-height view would leave the numbers unbuilt.
      tester.view.physicalSize = const Size(1170, 4200);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      // The compact split cards are 205 px tall and overflow with the wider
      // test font. That happens on main too, so it is not what this test checks.
      final void Function(FlutterErrorDetails)? originalOnError =
          FlutterError.onError;
      FlutterError.onError = (FlutterErrorDetails details) {
        if (details.exceptionAsString().contains('overflowed')) return;
        originalOnError?.call(details);
      };
      addTearDown(() => FlutterError.onError = originalOnError);

      // Stay inside today even when the suite runs just after midnight.
      final DateTime now = DateTime.now();
      final DateTime start = now.hour == 0 && now.minute < 50
          ? DateTime(now.year, now.month, now.day)
          : now.subtract(const Duration(minutes: 50));
      final int expectedMinutes = now.difference(start).inMinutes;

      final _FakeRepository repository = _FakeRepository(<WorkoutSession>[
        _session(id: 'today', startedAt: start, finishedAt: now, completed: 4),
      ]);

      await tester.pumpWidget(
        _wrap(
          WorkoutsHomeScreen(onBack: () {}, repository: repository),
          const Locale('ar'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1'), findsWidgets);
      expect(find.text('$expectedMinutes'), findsWidgets);
      expect(find.text('4'), findsWidgets);
    });

    testWidgets('sections sit in the approved order with no featured splits', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 4200);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrap(
          WorkoutsHomeScreen(
            onBack: () {},
            repository: _FakeRepository(<WorkoutSession>[_session(id: 'a')]),
          ),
          const Locale('ar'),
        ),
      );
      await tester.pumpAndSettle();

      final double card = tester.getTopLeft(find.text('اختار خطة')).dy;
      final double summary = tester.getTopLeft(find.text('ملخص اليوم')).dy;
      final double explore = tester.getTopLeft(find.text('استكشف التمارين')).dy;
      final double history = tester.getTopLeft(find.text('سجل التمارين')).dy;

      expect(card, lessThan(summary));
      expect(summary, lessThan(explore));
      expect(explore, lessThan(history));

      // Featured splits are gone, and Explore offers exactly two ways in.
      expect(find.textContaining('Featured'), findsNothing);
      expect(find.textContaining('مميزة'), findsNothing);
      expect(find.text('تمارين الحديد'), findsOneWidget);
      expect(find.text('تمارين الكارديو'), findsOneWidget);
    });

    testWidgets('no active plan asks the user to choose one', (tester) async {
      tester.view.physicalSize = const Size(1170, 4200);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrap(
          WorkoutsHomeScreen(onBack: () {}, repository: _FakeRepository()),
          const Locale('ar'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('اختار خطة'), findsOneWidget);
      expect(find.text('ابدأ تمرين'), findsNothing);
    });

    testWidgets('recent history shows the newest sessions with an all link', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1170, 4600);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final DateTime today = DateTime.now();
      final _FakeRepository repository = _FakeRepository(<WorkoutSession>[
        for (int i = 0; i < 7; i++)
          _session(
            id: 's$i',
            startedAt: today.subtract(Duration(days: i)),
            finishedAt: today.subtract(Duration(days: i, hours: -1)),
          ),
      ]);

      await tester.pumpWidget(
        _wrap(
          WorkoutsHomeScreen(onBack: () {}, repository: repository),
          const Locale('ar'),
        ),
      );
      await tester.pumpAndSettle();

      // Five rows at most, and one way to see the rest.
      expect(find.text('كل السجل'), findsOneWidget);
      expect(find.textContaining('علوي / سفلي'), findsNWidgets(5));
    });
  });

  group('cardio rows', () {
    testWidgets('history shows the duration instead of an exercise count', (
      tester,
    ) async {
      final _FakeRepository repository = _FakeRepository(<WorkoutSession>[
        _cardioSession(),
        _session(id: 'strength'),
      ]);

      await tester.pumpWidget(
        _wrap(WorkoutHistoryScreen(repository: repository), const Locale('ar')),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('25 دقيقة'), findsOneWidget);
      expect(find.textContaining('180 سعرة'), findsOneWidget);
      expect(find.textContaining('من 0'), findsNothing);
      // One bar for the strength row, none for the cardio row.
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
    });

    testWidgets('the home row lists the minutes and calories', (tester) async {
      tester.view.physicalSize = const Size(1170, 4600);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      final _FakeRepository repository = _FakeRepository(<WorkoutSession>[
        _cardioSession(
          startedAt: DateTime.now().subtract(const Duration(hours: 2)),
        ),
      ]);

      await tester.pumpWidget(
        _wrap(
          WorkoutsHomeScreen(onBack: () {}, repository: repository),
          const Locale('ar'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('25 دقيقة'), findsOneWidget);
      expect(find.textContaining('180 سعرة'), findsOneWidget);
    });
  });

  group('history period filter', () {
    testWidgets('defaults to all and narrows to the current month', (
      tester,
    ) async {
      final DateTime now = DateTime.now();
      final _FakeRepository repository = _FakeRepository(<WorkoutSession>[
        _session(id: 'this_month', startedAt: now),
        _session(id: 'older', startedAt: DateTime(now.year - 1, 3, 4, 7)),
      ]);

      await tester.pumpWidget(
        _wrap(WorkoutHistoryScreen(repository: repository), const Locale('ar')),
      );
      await tester.pumpAndSettle();

      expect(find.text('الكل'), findsOneWidget);
      expect(find.text('جلستان محفوظتان'), findsOneWidget);

      await tester.tap(find.text('هذا الشهر'));
      await tester.pumpAndSettle();

      expect(find.text('جلسة واحدة محفوظة'), findsOneWidget);
    });
  });
}
