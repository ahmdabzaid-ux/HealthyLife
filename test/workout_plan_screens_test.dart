import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/bro_split_plan.dart';
import 'package:healthylife/models/workout_models.dart';
import 'package:healthylife/screens/workouts/bro_split_day_screen.dart';
import 'package:healthylife/screens/workouts/bro_split_schedule_screen.dart';
import 'package:healthylife/screens/workouts/workout_split_preview_screen.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The schedule page for the Bro Split and the routing page that decides where
/// each split opens.
Widget _app(Widget home) => MaterialApp(
  supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
  localizationsDelegates: const <LocalizationsDelegate<Object>>[
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: home,
);

const WorkoutSplit _placeholderSplit = WorkoutSplit(
  id: 'full_body',
  titleEn: 'Full Body',
  titleAr: 'الجسم كامل',
  descriptionEn: 'Every muscle in one session.',
  descriptionAr: 'كل العضلات في جلسة واحدة.',
  icon: Icons.fitness_center,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('BroSplitScheduleScreen', () {
    testWidgets('lists the whole week, rest days included', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1000, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(const BroSplitScheduleScreen()));
      await tester.pump();

      for (final BroSplitTrainingDay day in BroSplitPlan.days) {
        expect(
          find.text(day.titleEn),
          findsWidgets,
          reason: 'day ${day.dayNumber} is missing from the schedule',
        );
      }
    });

    testWidgets('a day opens its own screen', (WidgetTester tester) async {
      await tester.pumpWidget(_app(const BroSplitScheduleScreen()));
      await tester.pump();

      final BroSplitTrainingDay first = BroSplitPlan.days.first;
      await tester.tap(find.text(first.titleEn));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(BroSplitDayScreen), findsOneWidget);
    });
  });

  group('WorkoutSplitPreviewScreen', () {
    testWidgets('a split with no plan yet says so', (WidgetTester tester) async {
      await tester.pumpWidget(
        _app(const WorkoutSplitPreviewScreen(split: _placeholderSplit)),
      );
      await tester.pump();

      expect(find.text(_placeholderSplit.titleEn), findsWidgets);
      expect(find.textContaining('does not have a complete plan'), findsOneWidget);
    });
  });
}
