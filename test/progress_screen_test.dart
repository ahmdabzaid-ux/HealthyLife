import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/models/sleep_record.dart';
import 'package:healthylife/models/workout_session.dart';
import 'package:healthylife/screens/home/home_screen.dart';
import 'package:healthylife/screens/progress/progress_screen.dart';
import 'package:healthylife/services/local_nutrition_repository.dart';
import 'package:healthylife/services/local_sleep_repository.dart';
import 'package:healthylife/services/local_water_repository.dart';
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
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SerialQueue.resetForTesting();
  });

  testWidgets('a week with no records shows an empty state, not zeros', (
    WidgetTester tester,
  ) async {
    // Tall enough that every card is built, not just the ones on screen.
    tester.view.physicalSize = const Size(1200, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(ProgressScreen()));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('No records in the last 7 days yet'),
      findsOneWidget,
    );
    expect(find.textContaining('No sessions'), findsOneWidget);
    expect(find.textContaining('No days logged'), findsNWidgets(2));
    expect(find.textContaining('No nights logged'), findsOneWidget);
  });

  testWidgets('totals come from the records the other tabs wrote', (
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
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('1 session'), findsOneWidget);
    expect(find.textContaining('45 min total, 2 exercises'), findsOneWidget);
    expect(find.textContaining('300 kcal'), findsOneWidget);
    // 1500 ml over the one day that has water, not over seven days.
    expect(find.textContaining('1.5 L'), findsOneWidget);
    expect(find.textContaining('7 h'), findsOneWidget);
  });

  testWidgets('the dashboard steps card shows no invented step count', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app(const HomeScreen()));
    await tester.pumpAndSettle();

    expect(find.text('7,250'), findsNothing);
    expect(find.text('73%'), findsNothing);
    expect(
      find.textContaining('Step counting is not connected yet'),
      findsOneWidget,
    );
  });

  // The new copy is longer than the numbers it replaced, so check it still
  // fits a phone in both languages.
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

  testWidgets('the progress tab fits a phone screen', (
    WidgetTester tester,
  ) async {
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

    await tester.pumpWidget(
      _app(
        ProgressScreen(waterRepository: water, nutritionRepository: nutrition),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
