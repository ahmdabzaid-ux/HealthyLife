import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/bro_split_plan.dart';
import 'package:healthylife/screens/workouts/bro_split_day_screen.dart';
import 'package:healthylife/screens/workouts/bro_split_overview_screen.dart';
import 'package:healthylife/screens/workouts/workout_active_plan.dart';
import 'package:healthylife/screens/workouts/workout_plan_day_screen.dart';
import 'package:healthylife/screens/workouts/workout_plan_overview_screen.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/workout_plan_selection_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Today's day of the split the user picked.
///
/// 12 December 2026 is a Saturday, 14 December a Monday, 15 December a
/// Tuesday.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final DateTime saturday = DateTime(2026, 12, 12);
  final DateTime tuesday = DateTime(2026, 12, 15);
  // Monday is a rest day in the Bro Split; Tuesday is a rest day in Arnold.
  final DateTime monday = DateTime(2026, 12, 14);

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AccountScope.set(null);
  });

  group('loadActivePlanDay', () {
    test('no split picked means no active plan', () async {
      expect(await loadActivePlanDay(today: saturday), isNull);
    });

    test('an empty saved value is the same as nothing picked', () async {
      await WorkoutPlanSelectionRepository().selectSplit('');

      expect(await loadActivePlanDay(today: saturday), isNull);
    });

    test('the Bro Split gives the day whose name matches today', () async {
      await WorkoutPlanSelectionRepository().selectSplit(BroSplitPlan.splitId);

      final ActivePlanDay? active = await loadActivePlanDay(today: saturday);

      expect(active, isNotNull);
      expect(active!.splitId, 'bro_split');
      expect(active.dayTitleEn, 'Chest Day');
      expect(active.isRestDay, isFalse);
      expect(active.exerciseCount, greaterThan(0));
      expect(active.broDay, isNotNull);
      expect(active.plan, isNull);
    });

    test('a rest day comes back marked as a rest day', () async {
      await WorkoutPlanSelectionRepository().selectSplit(BroSplitPlan.splitId);

      final ActivePlanDay? active = await loadActivePlanDay(today: monday);

      expect(active!.isRestDay, isTrue);
      expect(active.exerciseCount, 0);
      expect(active.dayTitleEn, isNotEmpty);
    });

    test('a catalogue split gives the plan and its day', () async {
      await WorkoutPlanSelectionRepository().selectSplit('arnold_split');

      final ActivePlanDay? active = await loadActivePlanDay(today: saturday);

      expect(active!.splitId, 'arnold_split');
      expect(active.plan, isNotNull);
      expect(active.planDay, isNotNull);
      expect(active.broDay, isNull);
      expect(active.titleEn, active.plan!.titleEn);
      expect(active.dayTitleEn, active.planDay!.titleEn);
      expect(active.exerciseCount, active.planDay!.exercises.length);
    });

    test('a Tuesday on a split with a rest day there is a rest day', () async {
      await WorkoutPlanSelectionRepository().selectSplit('arnold_split');

      final ActivePlanDay? active = await loadActivePlanDay(today: tuesday);

      expect(active!.isRestDay, isTrue);
      expect(active.exerciseCount, 0);
    });

    test('a split that has no plan yet gives nothing', () async {
      await WorkoutPlanSelectionRepository().selectSplit('full_body');

      expect(await loadActivePlanDay(today: saturday), isNull);
    });

    test('every split the user can pick either has a plan or says so', () async {
      for (final String splitId in <String>[
        'bro_split',
        'arnold_split',
        'upper_lower',
        'push_pull_legs',
        'anterior_posterior',
      ]) {
        await WorkoutPlanSelectionRepository().selectSplit(splitId);
        expect(
          await loadActivePlanDay(today: saturday),
          isNotNull,
          reason: '$splitId is selectable but has no plan',
        );
      }
    });
  });

  group('openActivePlanDay', () {
    Widget host(ActivePlanDay child) => MaterialApp(
      supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
      localizationsDelegates: const <LocalizationsDelegate<Object>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(
        body: Builder(
          builder: (BuildContext context) => TextButton(
            onPressed: () => openActivePlanDay(context, child),
            child: const Text('go'),
          ),
        ),
      ),
    );

    testWidgets('a training day opens that day of the plan', (
      WidgetTester tester,
    ) async {
      await WorkoutPlanSelectionRepository().selectSplit('arnold_split');
      final ActivePlanDay active = (await loadActivePlanDay(today: saturday))!;

      await tester.pumpWidget(host(active));
      await tester.tap(find.text('go'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(WorkoutPlanDayScreen), findsOneWidget);
    });

    testWidgets('a rest day opens the plan itself', (WidgetTester tester) async {
      await WorkoutPlanSelectionRepository().selectSplit('arnold_split');
      final ActivePlanDay active = (await loadActivePlanDay(today: tuesday))!;

      await tester.pumpWidget(host(active));
      await tester.tap(find.text('go'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(WorkoutPlanOverviewScreen), findsOneWidget);
    });

    testWidgets('the Bro Split day opens the Bro Split day screen', (
      WidgetTester tester,
    ) async {
      await WorkoutPlanSelectionRepository().selectSplit(BroSplitPlan.splitId);
      final ActivePlanDay active = (await loadActivePlanDay(today: saturday))!;

      await tester.pumpWidget(host(active));
      await tester.tap(find.text('go'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(BroSplitDayScreen), findsOneWidget);
    });

    testWidgets('the Bro Split rest day opens its overview', (
      WidgetTester tester,
    ) async {
      await WorkoutPlanSelectionRepository().selectSplit(BroSplitPlan.splitId);
      final ActivePlanDay active = (await loadActivePlanDay(today: monday))!;

      await tester.pumpWidget(host(active));
      await tester.tap(find.text('go'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(BroSplitOverviewScreen), findsOneWidget);
    });
  });
}
