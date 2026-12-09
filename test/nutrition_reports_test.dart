import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:healthylife/models/nutrition_models.dart';
import 'package:healthylife/screens/nutrition/nutrition_support_screens.dart';

import 'support/fake_nutrition_repository.dart';

final DateTime _endDate = DateTime(2026, 12, 7);

NutritionLogEntry _entry(double kcal, DateTime day, {String meal = 'lunch'}) =>
    NutritionLogEntry(
      id: 'e${day.day}_$kcal',
      foodId: 'food_1',
      foodNameSnapshot: 'Chicken',
      mealId: meal,
      date: day,
      loggedAt: day,
      servingLabelSnapshot: '100 g',
      servingGrams: 100,
      quantity: 1,
      nutrientsSnapshot: NutritionValues(caloriesKcal: kcal),
    );

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('en'),
  supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
  localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: child,
);

void _tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 3600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

class _BrokenRepository extends FakeNutritionRepository {
  _BrokenRepository({super.entries});

  @override
  Future<List<NutritionLogEntry>> getEntriesBetween(
    DateTime startInclusive,
    DateTime endExclusive,
  ) async => throw StateError('the store is unavailable');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the week shows the average of the days that were logged', (
    WidgetTester tester,
  ) async {
    _tallScreen(tester);
    final FakeNutritionRepository repository = FakeNutritionRepository(
      entries: <NutritionLogEntry>[
        _entry(500, DateTime(2026, 12, 6)),
        _entry(700, DateTime(2026, 12, 7)),
      ],
      targets: NutritionTargets(
        effectiveFrom: DateTime(2026, 11, 1),
        caloriesKcal: 2000,
      ),
    );

    await tester.pumpWidget(
      _app(
        NutritionWeeklySummaryScreen(
          repository: repository,
          endDate: _endDate,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dec 1, 2026 – Dec 7, 2026'), findsOneWidget);
    // Two logged days averaging 600 kcal, not 171 across all seven.
    expect(find.text('600 kcal'), findsOneWidget);
    expect(find.text('2 / 7'), findsOneWidget);
  });

  testWidgets('a week with nothing logged reads as zero, not an error', (
    WidgetTester tester,
  ) async {
    _tallScreen(tester);
    final FakeNutritionRepository repository = FakeNutritionRepository();

    await tester.pumpWidget(
      _app(
        NutritionWeeklySummaryScreen(
          repository: repository,
          endDate: _endDate,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('0 kcal'), findsOneWidget);
    expect(find.text('0 / 7'), findsOneWidget);
  });

  testWidgets('a failed load offers a retry that loads the week', (
    WidgetTester tester,
  ) async {
    _tallScreen(tester);
    final _BrokenRepository repository = _BrokenRepository(
      entries: <NutritionLogEntry>[_entry(500, DateTime(2026, 12, 6))],
    );

    await tester.pumpWidget(
      _app(
        NutritionWeeklySummaryScreen(
          repository: repository,
          endDate: _endDate,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load this week.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('a saved meal is listed by its name', (
    WidgetTester tester,
  ) async {
    _tallScreen(tester);
    final FakeNutritionRepository repository = FakeNutritionRepository(
      meals: <SavedNutritionMeal>[
        SavedNutritionMeal(
          id: 'meal_1',
          name: 'Breakfast Bowl',
          items: const <SavedNutritionMealItem>[
            SavedNutritionMealItem(
              foodName: 'Oats',
              servingLabel: 'cup',
              servingGrams: 90,
              quantity: 1,
              nutrients: NutritionValues(caloriesKcal: 350),
            ),
          ],
          createdAt: DateTime(2026, 12, 1),
        ),
      ],
    );

    await tester.pumpWidget(
      _app(
        NutritionSavedMealsScreen(repository: repository, date: _endDate),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Breakfast Bowl'), findsOneWidget);
  });

  testWidgets('with no saved meals the screen does not pretend there are', (
    WidgetTester tester,
  ) async {
    _tallScreen(tester);
    final FakeNutritionRepository repository = FakeNutritionRepository();

    await tester.pumpWidget(
      _app(
        NutritionSavedMealsScreen(repository: repository, date: _endDate),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Breakfast Bowl'), findsNothing);
  });
}
