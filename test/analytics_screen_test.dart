import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/services/storage/secure_store.dart';

import 'package:healthylife/app/app_palette.dart';
import 'package:healthylife/models/nutrition_models.dart';
import 'package:healthylife/models/sleep_record.dart';
import 'package:healthylife/models/workout_session.dart';
import 'package:healthylife/screens/progress/analytics_screen.dart';
import 'package:healthylife/services/local_nutrition_repository.dart';
import 'package:healthylife/services/local_sleep_repository.dart';
import 'package:healthylife/services/local_water_repository.dart';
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

/// Pushes the Analytics page the way the Progress overview does, and keeps the
/// destination it returns.
class _Host extends StatefulWidget {
  const _Host({required this.locale});

  final Locale locale;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  ProgressDestination? destination;

  @override
  Widget build(BuildContext context) {
    return _app(
      Builder(
        builder: (BuildContext context) => Center(
          child: ElevatedButton(
            onPressed: () async {
              destination = await Navigator.of(context)
                  .push<ProgressDestination>(
                    MaterialPageRoute<ProgressDestination>(
                      builder: (_) => AnalyticsScreen(
                        onOpenTab: (_) {},
                        onOpenWater: () {},
                      ),
                    ),
                  );
              setState(() {});
            },
            child: const Text('open analytics'),
          ),
        ),
      ),
      locale: widget.locale,
    );
  }
}

WorkoutSession _session(int daysAgo) {
  final now = DateTime.now();
  final start = DateTime(now.year, now.month, now.day - daysAgo, 18);
  return WorkoutSession(
    id: 'session_$daysAgo',
    splitId: 'split_1',
    splitTitleEn: 'Upper Lower',
    splitTitleAr: 'أعلى وأسفل',
    dayTitleEn: 'Upper',
    dayTitleAr: 'أعلى',
    startedAt: start,
    finishedAt: start.add(const Duration(minutes: 45)),
    status: WorkoutSessionStatus.completed,
    exercises: List<WorkoutSessionExercise>.generate(
      4,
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
}

Future<void> _seedEverything() async {
  final now = DateTime.now();
  final water = LocalWaterRepository();
  for (int i = 0; i < 6; i++) {
    await water.addEntry(
      amountMl: 2200,
      dateTime: DateTime(now.year, now.month, now.day - i, 12),
    );
  }
  await water.setDailyGoalMl(2000);

  final nutrition = LocalNutritionRepository();
  for (int i = 0; i < 5; i++) {
    await nutrition.addQuickCalories(
      caloriesKcal: 2000,
      mealId: 'lunch',
      date: DateTime(now.year, now.month, now.day - i, 13),
    );
  }
  await nutrition.saveTargets(
    NutritionTargets(
      effectiveFrom: DateTime(now.year, now.month, now.day - 30),
      caloriesKcal: 2000,
      proteinG: 150,
      carbsG: 200,
      fatG: 70,
    ),
  );

  final sleep = LocalSleepRepository();
  for (int i = 0; i < 4; i++) {
    final wake = DateTime(now.year, now.month, now.day - i - 1, 7);
    await sleep.addRecord(
      startAt: wake.subtract(const Duration(hours: 7)),
      wakeUpAt: wake,
      quality: SleepQuality.good,
      notes: '',
    );
  }

  final workouts = LocalWorkoutHistoryRepository();
  await workouts.saveSession(_session(1));
  await workouts.saveSession(_session(3));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SerialQueue.resetForTesting();
  });

  testWidgets('a new account gets four explicit empty states, never zeros', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(AnalyticsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('No workouts recorded yet'), findsOneWidget);
    expect(find.text('No meals logged yet'), findsOneWidget);
    expect(find.text('No water logged yet'), findsOneWidget);
    expect(find.text('No sleep recorded yet'), findsOneWidget);
    expect(find.text('0'), findsNothing);
  });

  testWidgets('the water link returns a water destination', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const _Host(locale: Locale('en')));
    await tester.tap(find.text('open analytics'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open the Water page'));
    await tester.pumpAndSettle();

    final host = tester.state<_HostState>(find.byType(_Host));
    expect(host.destination?.openWater, isTrue);
  });

  testWidgets('the workout link returns the workouts tab', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const _Host(locale: Locale('en')));
    await tester.tap(find.text('open analytics'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open workouts'));
    await tester.pumpAndSettle();

    final host = tester.state<_HostState>(find.byType(_Host));
    expect(host.destination?.tabIndex, 2);
  });

  testWidgets('records fill every section and the goal badge stays green', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 9000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await _seedEverything();

    await tester.pumpWidget(
      _app(
        AnalyticsScreen(onOpenTab: (_) {}, onOpenWater: () {}),
        locale: const Locale('ar'),
      ),
    );
    await tester.pumpAndSettle();

    // Workouts
    expect(find.text('التمارين'), findsOneWidget);
    expect(find.text('التمارين المكتملة'), findsOneWidget);
    expect(find.text('الهدف الأسبوعي: غير محدد بعد'), findsOneWidget);

    // Nutrition: the days on target are shown as a green badge.
    expect(find.text('التغذية'), findsOneWidget);
    expect(find.textContaining('داخل الهدف'), findsOneWidget);
    final badge = tester.widget<Text>(find.textContaining('داخل الهدف'));
    expect(badge.style?.color, AppPalette.light.success);

    // Water
    expect(find.text('المياه'), findsOneWidget);
    expect(find.text('الالتزام بشرب المياه'), findsOneWidget);

    // Sleep
    expect(find.text('النوم'), findsOneWidget);
    expect(find.text('متوسط النوم'), findsOneWidget);
    expect(find.text('متوسط الصحيان'), findsOneWidget);

    // Every module can be opened from the page.
    expect(find.text('افتح التمارين'), findsOneWidget);
    expect(find.text('افتح التغذية'), findsOneWidget);
    expect(find.text('افتح صفحة المياه'), findsOneWidget);
    expect(find.text('افتح النوم'), findsOneWidget);
  });

  testWidgets(
    'a section with records but no goal says so instead of guessing',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 9000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final now = DateTime.now();
      final water = LocalWaterRepository();
      await water.addEntry(
        amountMl: 1500,
        dateTime: DateTime(now.year, now.month, now.day, 12),
      );
      final nutrition = LocalNutritionRepository();
      await nutrition.addQuickCalories(
        caloriesKcal: 1800,
        mealId: 'lunch',
        date: DateTime(now.year, now.month, now.day, 13),
      );

      await tester.pumpWidget(_app(AnalyticsScreen()));
      await tester.pumpAndSettle();

      expect(find.textContaining('No calorie goal set'), findsOneWidget);
      expect(find.textContaining('No water goal set'), findsOneWidget);
      // The averages are still real numbers from the records.
      expect(find.textContaining('1,800'), findsWidgets);
      expect(find.textContaining('1.5'), findsWidgets);
    },
  );

  testWidgets('a period with nothing before it says there is no comparison', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final now = DateTime.now();
    final water = LocalWaterRepository();
    await water.addEntry(
      amountMl: 2000,
      dateTime: DateTime(now.year, now.month, now.day, 12),
    );

    await tester.pumpWidget(_app(AnalyticsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('No comparison period'), findsWidgets);
  });
}
