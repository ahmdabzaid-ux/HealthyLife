import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/screens/workouts/workout_plan_day_screen.dart';
import 'package:healthylife/screens/workouts/workout_plan_overview_screen.dart';
import 'package:healthylife/screens/workouts/workout_plan_schedule_screen.dart';
import 'package:healthylife/screens/workouts/workout_ui.dart';
import 'package:healthylife/services/workout_catalog.dart';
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
  });

  group('plan data', () {
    test('every catalogue split except the bro split has a plan', () {
      for (final split in WorkoutCatalog.splits) {
        if (split.id == 'bro_split') continue;
        expect(
          WorkoutPlanCatalog.planFor(split.id),
          isNotNull,
          reason: 'no plan for ${split.id}',
        );
      }
      expect(WorkoutPlanCatalog.planFor('not_a_split'), isNull);
    });

    test('each plan has seven ordered days with unique ids', () {
      expect(WorkoutPlanCatalog.plans.length, 4);
      for (final plan in WorkoutPlanCatalog.plans) {
        expect(plan.days.length, 7, reason: plan.splitId);
        expect(plan.days.map((day) => day.id).toSet().length, 7);
        for (var index = 0; index < plan.days.length; index++) {
          expect(plan.days[index].dayNumber, index + 1);
        }
        expect(plan.trainingDaysPerWeek, greaterThanOrEqualTo(4));
        expect(plan.totalSets, greaterThan(0));
        for (final day in plan.trainingDays) {
          expect(
            day.exercises,
            isNotEmpty,
            reason: '${plan.splitId}/${day.id}',
          );
          for (final exercise in day.exercises) {
            expect(exercise.sets, greaterThan(0));
            expect(exercise.restSeconds, greaterThan(0));
            expect(exercise.nameEn, isNotEmpty);
            expect(exercise.nameAr, isNotEmpty);
            expect(exercise.reps, isNotEmpty);
          }
        }
      }
    });

    test('training day titles are unique inside a plan', () {
      for (final plan in WorkoutPlanCatalog.plans) {
        final titles = plan.trainingDays
            .map((day) => day.titleEn)
            .toList(growable: false);
        expect(
          titles.toSet().length,
          titles.length,
          reason: '${plan.splitId} repeats a day title: $titles',
        );
      }
    });

    test('numeric ranges are wrapped in a left-to-right isolate', () {
      expect(workoutNumericRange('6–10'), '\u20666–10\u2069');
      expect(workoutNumericRange('60–120'), '\u206660–120\u2069');
    });

    test('every hero and exercise image asset is bundled', () async {
      for (final plan in WorkoutPlanCatalog.plans) {
        final paths = <String>{
          plan.heroImage,
          for (final day in plan.days)
            for (final exercise in day.exercises) exercise.imageAsset,
        };
        for (final path in paths) {
          final data = await rootBundle.load(path);
          expect(data.lengthInBytes, greaterThan(0), reason: path);
        }
      }
    });
  });

  group('screens render', () {
    for (final locale in const <Locale>[Locale('en'), Locale('ar')]) {
      for (final plan in WorkoutPlanCatalog.plans) {
        testWidgets('overview, schedule and every day: ${plan.splitId} '
            '(${locale.languageCode})', (tester) async {
          // Phone-sized surface so overflow on narrow screens is caught.
          tester.view.physicalSize = const Size(1170, 2532);
          tester.view.devicePixelRatio = 3.0;
          addTearDown(tester.view.reset);

          final title = locale.languageCode == 'ar'
              ? plan.titleAr
              : plan.titleEn;

          await tester.pumpWidget(
            _wrap(WorkoutPlanOverviewScreen(plan: plan), locale),
          );
          await tester.pumpAndSettle();
          expect(find.text(title), findsWidgets);
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(
            _wrap(WorkoutPlanScheduleScreen(plan: plan), locale),
          );
          await tester.pumpAndSettle();
          expect(find.textContaining(title), findsWidgets);
          expect(tester.takeException(), isNull);

          for (final day in plan.trainingDays) {
            await tester.pumpWidget(
              _wrap(WorkoutPlanDayScreen(plan: plan, day: day), locale),
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: '${plan.splitId}/${day.id}',
            );
            expect(
              find.text(
                locale.languageCode == 'ar' ? day.titleAr : day.titleEn,
              ),
              findsWidgets,
            );
          }
        });
      }
    }
  });

  testWidgets('day screen shows the real rest range and Arabic keeps ranges '
      'left to right', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    final plan = WorkoutPlanCatalog.planFor('arnold_split')!;
    final day = plan.trainingDays.first;

    await tester.pumpWidget(
      _wrap(WorkoutPlanDayScreen(plan: plan, day: day), const Locale('en')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Rest: \u206660–120\u2069 sec'), findsOneWidget);

    await tester.pumpWidget(
      _wrap(WorkoutPlanDayScreen(plan: plan, day: day), const Locale('ar')),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('\u2066'), findsWidgets);
  });
}
