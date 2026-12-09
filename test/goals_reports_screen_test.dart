import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/services/storage/secure_store.dart';

import 'package:healthylife/models/nutrition_models.dart';
import 'package:healthylife/models/sleep_record.dart';
import 'package:healthylife/models/workout_session.dart';
import 'package:healthylife/screens/progress/goals_reports_screen.dart';
import 'package:healthylife/screens/progress/report_pdf.dart';
import 'package:healthylife/services/local_nutrition_repository.dart';
import 'package:healthylife/services/local_sleep_repository.dart';
import 'package:healthylife/services/local_water_repository.dart';
import 'package:healthylife/services/local_weight_repository.dart';
import 'package:healthylife/services/local_workout_goal_repository.dart';
import 'package:healthylife/services/local_workout_history_repository.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';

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

WorkoutSession _session(String id, DateTime startedAt) => WorkoutSession(
  id: id,
  splitId: 'split_1',
  splitTitleEn: 'Upper Lower',
  splitTitleAr: 'أعلى وأسفل',
  dayTitleEn: 'Upper',
  dayTitleAr: 'أعلى',
  startedAt: startedAt,
  finishedAt: startedAt.add(const Duration(minutes: 45)),
  status: WorkoutSessionStatus.completed,
  exercises: List<WorkoutSessionExercise>.generate(
    3,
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
  ),
);

/// A 1x1 PNG, enough to prove the PDF writer embeds an image.
final Uint8List _onePixelPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SerialQueue.resetForTesting();
  });

  group('the PDF writer', () {
    test('wraps the captured report in one A4 page', () async {
      final bytes = await buildMonthlyReportPdf(imagePng: _onePixelPng);

      expect(bytes.length, greaterThan(500));
      expect(latin1.decode(bytes.sublist(0, 4)), '%PDF');
      final raw = latin1.decode(bytes);
      expect(raw, contains('/Type/Page'));
      expect(raw, contains('/MediaBox[0 0 595'));
      expect(raw, contains('/XObject'));
    });
  });

  testWidgets('a new account sees goals marked not set, never a fake number', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 5000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(GoalsReportsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Your goals'), findsOneWidget);
    expect(find.text('Not set'), findsNWidgets(4));
    // The weekly target is real but nothing is logged, so the row is neutral
    // instead of a red missed goal on a brand new account.
    expect(find.text('No workouts yet'), findsOneWidget);
    expect(find.text('Below goal'), findsNothing);
    expect(find.text('No measurement yet'), findsOneWidget);
    expect(find.textContaining('No records this month yet'), findsOneWidget);
    expect(find.textContaining('Two months of records'), findsOneWidget);
    // Nothing to export, so no export button promises a file.
    expect(find.text('Export this month as PDF'), findsNothing);
  });

  testWidgets('the goals card reads the records and the stored targets', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 5000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final now = DateTime.now();
    final weights = LocalWeightRepository();
    await weights.addEntry(
      weightKg: 92,
      recordedAt: DateTime(now.year, now.month, now.day - 20, 8),
    );
    await weights.addEntry(
      weightKg: 86.4,
      recordedAt: DateTime(now.year, now.month, now.day - 1, 8),
    );
    await weights.setTargetWeightKg(80);

    final workouts = LocalWorkoutHistoryRepository();
    await workouts.saveSession(
      _session('a', DateTime(now.year, now.month, now.day, 18)),
    );

    final nutrition = LocalNutritionRepository();
    await nutrition.addQuickCalories(
      caloriesKcal: 1900,
      mealId: 'lunch',
      date: DateTime(now.year, now.month, now.day, 13),
    );
    await nutrition.saveTargets(
      NutritionTargets(
        effectiveFrom: DateTime(now.year, now.month, now.day - 30),
        caloriesKcal: 2000,
      ),
    );

    final water = LocalWaterRepository();
    await water.addEntry(
      amountMl: 1500,
      dateTime: DateTime(now.year, now.month, now.day, 12),
    );
    await water.setDailyGoalMl(2500);

    final sleep = LocalSleepRepository();
    final wake = DateTime(now.year, now.month, now.day - 1, 7);
    await sleep.addRecord(
      startAt: wake.subtract(const Duration(hours: 7)),
      wakeUpAt: wake,
      quality: SleepQuality.good,
      notes: '',
    );

    await tester.pumpWidget(
      _app(
        GoalsReportsScreen(
          weightRepository: weights,
          workoutRepository: workouts,
          nutritionRepository: nutrition,
          waterRepository: water,
          sleepRepository: sleep,
          workoutGoalRepository: LocalWorkoutGoalRepository(),
          onOpenTab: (_) {},
          onOpenWater: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Weight: 86.4 of 80, about halfway.
    expect(find.textContaining('86.4 of 80.0 kg'), findsOneWidget);
    // The default weekly target is 3 and one session is done.
    expect(find.text('1 of 3 sessions'), findsOneWidget);
    expect(find.text('Default target'), findsOneWidget);
    // Calories landed inside the 10% band.
    expect(find.text('Inside the goal'), findsWidgets);
    // Water and sleep are both under their goals.
    expect(find.text('Below goal'), findsNWidgets(2));
    // The report table has real values, and there is something to export.
    expect(find.text('Workouts'), findsWidgets);
    expect(find.text('Export this month as PDF'), findsOneWidget);
  });

  testWidgets('the weekly target can be changed and is stored', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 5000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final goals = LocalWorkoutGoalRepository();
    await tester.pumpWidget(
      _app(
        GoalsReportsScreen(
          workoutGoalRepository: goals,
          onOpenTab: (_) {},
          onOpenWater: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Weekly workouts'));
    await tester.pumpAndSettle();

    expect(find.text('Weekly workout target'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save target'));
    await tester.pumpAndSettle();

    expect(await goals.getWeeklyTarget(), 4);
    expect(await goals.hasCustomWeeklyTarget(), isTrue);
    expect(find.text('0 of 4 sessions'), findsOneWidget);
    expect(find.text('Default target'), findsNothing);
  });

  testWidgets('the Arabic page reads right to left with Arabic labels', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 5000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(GoalsReportsScreen(), locale: const Locale('ar')),
    );
    await tester.pumpAndSettle();

    expect(find.text('أهدافك'), findsOneWidget);
    expect(find.text('تقرير الشهر'), findsOneWidget);
    expect(find.text('تحليلاتك'), findsOneWidget);
    expect(find.text('غير محدد'), findsNWidgets(4));
    expect(tester.takeException(), isNull);
  });
}
