import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/services/storage/secure_store.dart';

import 'package:healthylife/models/sleep_record.dart';
import 'package:healthylife/models/workout_session.dart';
import 'package:healthylife/screens/home/home_screen.dart';
import 'package:healthylife/screens/progress/analytics_screen.dart';
import 'package:healthylife/screens/progress/goals_reports_screen.dart';
import 'package:healthylife/screens/progress/progress_screen.dart';
import 'package:healthylife/services/local_nutrition_repository.dart';
import 'package:healthylife/services/steps/fake_steps_service.dart';
import 'package:healthylife/services/steps/steps_controller.dart';
import 'package:healthylife/services/local_sleep_repository.dart';
import 'package:healthylife/services/local_water_repository.dart';
import 'package:healthylife/services/local_weight_repository.dart';
import 'package:healthylife/services/local_workout_history_repository.dart';

Widget _app(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
  locale: locale,
  localizationsDelegates: const <LocalizationsDelegate<Object>>[
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
  home: child,
);

WorkoutSession _session({
  required DateTime startedAt,
  required int minutes,
  required int completedExercises,
}) {
  final exercises = List<WorkoutSessionExercise>.generate(
    completedExercises,
    (index) => WorkoutSessionExercise(
      id: 'ex_$index',
      nameEn: 'Bench Press',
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
  );
  return WorkoutSession(
    id: 'session_1',
    splitId: 'split_1',
    splitTitleEn: 'Upper Lower',
    splitTitleAr: 'أعلى وأسفل',
    dayTitleEn: 'Upper',
    dayTitleAr: 'أعلى',
    startedAt: startedAt,
    finishedAt: startedAt.add(Duration(minutes: minutes)),
    status: WorkoutSessionStatus.completed,
    exercises: exercises,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SerialQueue.resetForTesting();
  });

  testWidgets('a new account gets the start-here page, not zeros', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(ProgressScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Start with a goal'), findsOneWidget);
    expect(find.text('Set goal'), findsOneWidget);
    expect(find.text('Add weight'), findsOneWidget);
    expect(find.text('Start tracking your weight'), findsOneWidget);
    // Nothing is invented: the weight card carries no number at all, and no
    // indicator claims "no data yet" because the page has no indicators yet.
    expect(find.text('—'), findsNothing);
    expect(find.textContaining('kg'), findsNothing);
    expect(find.text('no data yet'), findsNothing);
  });

  testWidgets('the overview reads the records the other tabs wrote', (
    WidgetTester tester,
  ) async {
    final now = DateTime.now();
    final water = LocalWaterRepository();
    await water.addEntry(amountMl: 1000, dateTime: now);
    await water.addEntry(amountMl: 500, dateTime: now);

    final nutrition = LocalNutritionRepository();
    await nutrition.addQuickCalories(
      caloriesKcal: 300,
      mealId: 'breakfast',
      date: now,
    );

    final sleep = LocalSleepRepository();
    await sleep.addRecord(
      // Ends two days back so the record is in the past at any hour.
      startAt: DateTime(now.year, now.month, now.day - 2, 23),
      wakeUpAt: DateTime(now.year, now.month, now.day - 1, 6),
      quality: SleepQuality.good,
      notes: '',
    );

    final workouts = LocalWorkoutHistoryRepository();
    await workouts.saveSession(
      _session(
        startedAt: DateTime(now.year, now.month, now.day, 18),
        minutes: 45,
        completedExercises: 2,
      ),
    );

    final weights = LocalWeightRepository();
    await weights.addEntry(
      weightKg: 86.0,
      recordedAt: DateTime(now.year, now.month, now.day - 5, 8),
    );
    await weights.addEntry(
      weightKg: 86.4,
      recordedAt: DateTime(now.year, now.month, now.day, 8),
    );

    tester.view.physicalSize = const Size(1200, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(
        ProgressScreen(
          waterRepository: water,
          nutritionRepository: nutrition,
          sleepRepository: sleep,
          workoutRepository: workouts,
          weightRepository: weights,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('86.4'), findsOneWidget);
    // The change card compares the newest measurement with the older one.
    expect(find.textContaining('+0.4'), findsOneWidget);
    expect(find.text('1 session'), findsOneWidget);
    // One day with food and one day with water.
    expect(find.text('1 day'), findsNWidgets(2));
    expect(find.text('7:00 h'), findsOneWidget);
    expect(find.text('no data yet'), findsNothing);
  });

  testWidgets('the overview opens the analytics page', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 3600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final weights = LocalWeightRepository();
    await weights.addEntry(
      weightKg: 86.4,
      recordedAt: DateTime.now().subtract(const Duration(days: 2)),
    );

    await tester.pumpWidget(_app(ProgressScreen(weightRepository: weights)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open analytics'));
    await tester.pumpAndSettle();

    expect(find.byType(AnalyticsScreen), findsOneWidget);
    expect(find.text('Workouts'), findsOneWidget);
    expect(find.text('Nutrition'), findsOneWidget);
    expect(find.text('Water'), findsOneWidget);
    expect(find.text('Sleep'), findsOneWidget);
  });

  testWidgets('the overview opens goals and reports', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 3600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final weights = LocalWeightRepository();
    await weights.addEntry(
      weightKg: 86.4,
      recordedAt: DateTime.now().subtract(const Duration(days: 2)),
    );

    await tester.pumpWidget(_app(ProgressScreen(weightRepository: weights)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Goals & reports'));
    await tester.pumpAndSettle();

    expect(find.byType(GoalsReportsScreen), findsOneWidget);
    expect(find.text('Your goals'), findsOneWidget);
    expect(find.text('Monthly report'), findsOneWidget);
    expect(find.text('Your insights'), findsOneWidget);
  });

  testWidgets('the period filter changes which records count', (
    WidgetTester tester,
  ) async {
    final now = DateTime.now();
    final workouts = LocalWorkoutHistoryRepository();
    // Ten days back: inside the month, outside the week.
    await workouts.saveSession(
      _session(
        startedAt: DateTime(now.year, now.month, now.day - 10, 18),
        minutes: 40,
        completedExercises: 3,
      ),
    );

    tester.view.physicalSize = const Size(1200, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(ProgressScreen(workoutRepository: workouts)));
    await tester.pumpAndSettle();

    expect(find.text('1 session'), findsOneWidget);

    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();

    // The only record left the window, so the page drops back to the
    // start-here state instead of showing an empty week of zeros.
    expect(find.text('1 session'), findsNothing);
    expect(find.text('Start with a goal'), findsOneWidget);
  });

  testWidgets('a target weight turns the goal card into real progress', (
    WidgetTester tester,
  ) async {
    final now = DateTime.now();
    final weights = LocalWeightRepository();
    await weights.addEntry(
      weightKg: 92,
      recordedAt: DateTime(now.year, now.month, now.day - 30, 8),
    );
    await weights.addEntry(
      weightKg: 86.4,
      recordedAt: DateTime(now.year, now.month, now.day, 8),
    );
    await weights.setTargetWeightKg(80);

    tester.view.physicalSize = const Size(1200, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(ProgressScreen(weightRepository: weights)));
    await tester.pumpAndSettle();

    // (92 - 86.4) / (92 - 80) = 47%.
    expect(find.text('47%'), findsOneWidget);
    expect(find.textContaining('ناقصك'), findsNothing);
    expect(find.textContaining('6.4 kg to go'), findsOneWidget);
  });

  testWidgets('the dashboard steps card shows no invented step count', (
    WidgetTester tester,
  ) async {
    // No reading from the device yet: the card must say so, never a number.
    await tester.pumpWidget(
      _app(
        HomeScreen(
          stepsController: StepsController(
            service: FakeStepsService(steps: null),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('7,250'), findsNothing);
    expect(find.text('73%'), findsNothing);
    expect(find.textContaining('No step data yet'), findsOneWidget);
  });

  // The copy is longer than the numbers it replaced, so check it still fits a
  // phone in both languages.
  for (final locale in <Locale>[const Locale('en'), const Locale('ar')]) {
    testWidgets('the dashboard fits a phone screen (${locale.languageCode})', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_app(const HomeScreen(), locale: locale));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  }

  for (final locale in <Locale>[const Locale('en'), const Locale('ar')]) {
    testWidgets(
      'the progress overview fits a phone screen (${locale.languageCode})',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        final now = DateTime.now();
        final water = LocalWaterRepository();
        await water.addEntry(amountMl: 1000, dateTime: now);
        final nutrition = LocalNutritionRepository();
        await nutrition.addQuickCalories(
          caloriesKcal: 2100,
          mealId: 'lunch',
          date: now,
        );
        final weights = LocalWeightRepository();
        await weights.addEntry(
          weightKg: 92,
          recordedAt: DateTime(now.year, now.month, now.day - 20, 8),
        );
        await weights.addEntry(weightKg: 86.4, recordedAt: now);
        await weights.setTargetWeightKg(80);

        await tester.pumpWidget(
          _app(
            ProgressScreen(
              waterRepository: water,
              nutritionRepository: nutrition,
              weightRepository: weights,
            ),
            locale: locale,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );
  }
}
