import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:healthylife/models/nutrition_models.dart';
import 'package:healthylife/screens/nutrition/nutrition_support_screens.dart';

import 'support/fake_nutrition_repository.dart';

const NutritionValues _per100g = NutritionValues(
  caloriesKcal: 165,
  proteinG: 31,
  carbsG: 0,
  fatG: 3.6,
);

const FoodItem _chicken = FoodItem(
  id: 'food_1',
  name: 'Chicken Breast',
  nutrientsPer100g: _per100g,
  servings: <FoodServingOption>[
    FoodServingOption(id: 's100', label: '100 g', grams: 100),
  ],
  isCustom: true,
);

final DateTime _day = DateTime(2026, 12, 6);

NutritionLogEntry _entry() => NutritionLogEntry(
  id: 'entry_1',
  foodId: 'food_1',
  foodNameSnapshot: 'Chicken Breast',
  mealId: 'lunch',
  date: _day,
  loggedAt: _day,
  servingLabelSnapshot: '100 g',
  servingGrams: 100,
  quantity: 1,
  nutrientsSnapshot: _per100g,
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

/// Gives the test a screen tall enough to build the whole form.
void _tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 3600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the screen previews the calories for one serving', (
    WidgetTester tester,
  ) async {
    _tallScreen(tester);
    final FakeNutritionRepository repository = FakeNutritionRepository(
      foods: <FoodItem>[_chicken],
    );

    await tester.pumpWidget(
      _app(
        NutritionFoodDetailsScreen(
          repository: repository,
          food: _chicken,
          date: _day,
          mealId: 'lunch',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Chicken Breast'), findsWidgets);
    expect(find.text('165 kcal · 100 g × 1'), findsOneWidget);
    expect(find.text('Add to Lunch'), findsOneWidget);
  });

  testWidgets('adding logs the serving the screen showed', (
    WidgetTester tester,
  ) async {
    _tallScreen(tester);
    final FakeNutritionRepository repository = FakeNutritionRepository(
      foods: <FoodItem>[_chicken],
    );

    await tester.pumpWidget(
      _app(
        NutritionFoodDetailsScreen(
          repository: repository,
          food: _chicken,
          date: _day,
          mealId: 'lunch',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add to Lunch'));
    await tester.pumpAndSettle();

    expect(repository.added.length, 1);
    final NutritionLogEntry saved = repository.added.single;
    expect(saved.mealId, 'lunch');
    expect(saved.servingGrams, 100);
    expect(saved.quantity, 1);
    expect(saved.nutrientsSnapshot.caloriesKcal, closeTo(165, 0.001));
    expect(saved.date, _day);
  });

  testWidgets('editing an entry saves over it instead of adding another', (
    WidgetTester tester,
  ) async {
    _tallScreen(tester);
    final FakeNutritionRepository repository = FakeNutritionRepository(
      foods: <FoodItem>[_chicken],
      entries: <NutritionLogEntry>[_entry()],
    );

    await tester.pumpWidget(
      _app(
        NutritionFoodDetailsScreen(
          repository: repository,
          food: _chicken,
          date: _day,
          mealId: 'lunch',
          entry: _entry(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Save Changes'), findsOneWidget);

    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(repository.added, isEmpty);
    expect(repository.updated, isNotNull);
    expect(repository.updated!.id, 'entry_1');
    expect(repository.updated!.quantity, 1);
    expect(repository.updated!.isDeleted, isFalse);
  });

  testWidgets('a failed save says so and keeps the screen open', (
    WidgetTester tester,
  ) async {
    _tallScreen(tester);
    final FakeNutritionRepository repository = FakeNutritionRepository(
      foods: <FoodItem>[_chicken],
    )..failOnSave = true;

    await tester.pumpWidget(
      _app(
        NutritionFoodDetailsScreen(
          repository: repository,
          food: _chicken,
          date: _day,
          mealId: 'lunch',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add to Lunch'));
    await tester.pumpAndSettle();

    expect(repository.added, isEmpty);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Add to Lunch'), findsOneWidget);
  });
}
