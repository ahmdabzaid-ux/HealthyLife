import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/bro_split_plan.dart';
import 'package:healthylife/models/workout_plan_view.dart';
import 'package:healthylife/screens/workouts/workout_shared_widgets.dart';

/// The widgets every plan screen is built from, driven with the real Bro Split
/// data so a day with work and a rest day both get rendered.
Widget _app(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
  locale: locale,
  supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
  localizationsDelegates: const <LocalizationsDelegate<Object>>[
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

WorkoutDayView get _trainingDay =>
    BroSplitPlan.days.firstWhere((BroSplitTrainingDay day) => !day.isRestDay);

WorkoutDayView get _restDay =>
    BroSplitPlan.days.firstWhere((BroSplitTrainingDay day) => day.isRestDay);

void main() {
  group('WorkoutPlanStat', () {
    testWidgets('shows the number, its label and its icon', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const WorkoutPlanStat(
            icon: Icons.event_repeat,
            value: '5',
            label: 'أيام',
          ),
        ),
      );

      expect(find.text('5'), findsOneWidget);
      expect(find.text('أيام'), findsOneWidget);
      expect(find.byIcon(Icons.event_repeat), findsOneWidget);
    });
  });

  group('the small chips', () {
    testWidgets('both chips show their text', (WidgetTester tester) async {
      await tester.pumpWidget(
        _app(
          const Column(
            children: <Widget>[
              WorkoutMiniChip(text: 'متوسط'),
              WorkoutDayChip(label: 'السبت'),
            ],
          ),
        ),
      );

      expect(find.text('متوسط'), findsOneWidget);
      expect(find.text('السبت'), findsOneWidget);
    });
  });

  group('WorkoutDayPreviewRow', () {
    testWidgets('a training day says which day it is and how many exercises', (
      WidgetTester tester,
    ) async {
      final WorkoutDayView day = _trainingDay;

      await tester.pumpWidget(_app(WorkoutDayPreviewRow(day: day)));

      expect(find.text('Day ${day.dayNumber} • ${day.dayEn}'), findsOneWidget);
      expect(find.text(day.titleEn), findsOneWidget);
      expect(find.textContaining('${day.exercises.length}'), findsWidgets);
    });

    testWidgets('a rest day shows the recovery icon instead of exercises', (
      WidgetTester tester,
    ) async {
      final WorkoutDayView day = _restDay;

      await tester.pumpWidget(_app(WorkoutDayPreviewRow(day: day)));

      expect(find.byIcon(Icons.bedtime_rounded), findsOneWidget);
      expect(find.byIcon(Icons.fitness_center_rounded), findsNothing);
      expect(find.text(day.titleEn), findsOneWidget);
    });

    testWidgets('in Arabic the day label is Arabic', (WidgetTester tester) async {
      final WorkoutDayView day = _trainingDay;

      await tester.pumpWidget(
        _app(
          WorkoutDayPreviewRow(day: day),
          locale: const Locale('ar'),
        ),
      );

      expect(
        find.text('اليوم ${day.dayNumber} • ${day.dayAr}'),
        findsOneWidget,
      );
      expect(find.text(day.titleAr), findsOneWidget);
    });
  });

  group('WorkoutScheduleDayCard', () {
    testWidgets('shows the day and reports the tap', (
      WidgetTester tester,
    ) async {
      final WorkoutDayView day = _trainingDay;
      int taps = 0;

      await tester.pumpWidget(
        _app(
          WorkoutScheduleDayCard(day: day, onTap: () => taps += 1),
        ),
      );

      expect(find.text('Day ${day.dayNumber} • ${day.dayEn}'), findsOneWidget);
      expect(find.text(day.titleEn), findsOneWidget);

      await tester.tap(find.byType(WorkoutScheduleDayCard));
      expect(taps, 1);
    });

    testWidgets('a rest day card still opens', (WidgetTester tester) async {
      final WorkoutDayView day = _restDay;
      int taps = 0;

      await tester.pumpWidget(
        _app(WorkoutScheduleDayCard(day: day, onTap: () => taps += 1)),
      );

      await tester.tap(find.byType(WorkoutScheduleDayCard));
      expect(taps, 1);
      expect(find.byIcon(Icons.bedtime_rounded), findsWidgets);
    });
  });

  group('WorkoutExercisePreviewCard', () {
    testWidgets('shows the exercise it was given', (WidgetTester tester) async {
      final WorkoutExerciseView exercise = _trainingDay.exercises.first;

      await tester.pumpWidget(
        _app(WorkoutExercisePreviewCard(exercise: exercise, index: 1)),
      );

      expect(find.textContaining(exercise.nameEn), findsOneWidget);
      expect(find.textContaining('${exercise.sets}'), findsWidgets);
      expect(find.textContaining(exercise.reps), findsWidgets);
    });

    testWidgets('a missing exercise image falls back to an icon', (
      WidgetTester tester,
    ) async {
      const WorkoutExerciseView missing = _NoImageExercise();

      await tester.pumpWidget(
        _app(const WorkoutExercisePreviewCard(exercise: missing, index: 2)),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.fitness_center_rounded), findsWidgets);
    });
  });
}

/// An exercise whose image is not in the bundle, which is what the fallback in
/// the card is for.
class _NoImageExercise implements WorkoutExerciseView {
  const _NoImageExercise();

  @override
  String get nameEn => 'Bench Press';
  @override
  String get nameAr => 'ضغط الصدر';
  @override
  String get muscleEn => 'Chest';
  @override
  String get muscleAr => 'الصدر';
  @override
  String get equipmentEn => 'Barbell';
  @override
  String get equipmentAr => 'بار';
  @override
  int get sets => 3;
  @override
  String get reps => '8–12';
  @override
  int get restSeconds => 90;
  @override
  String get imageAsset => 'assets/workouts/exercises/not_there.jpg';
}
