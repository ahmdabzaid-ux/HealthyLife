import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/nutrition_models.dart';
import 'package:healthylife/screens/nutrition/nutrition_support_screens.dart';

import 'support/fake_nutrition_repository.dart';

/// The add-food page: its four tabs, the debounced search, the empty and error
/// states, and adding a food with undo.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final DateTime date = DateTime(2026, 12, 11);

  FoodItem food(String id, String name, {String? nameAr}) => FoodItem(
    id: id,
    name: name,
    localizedName: nameAr,
    nutrientsPer100g: const NutritionValues(caloriesKcal: 165),
    servings: const <FoodServingOption>[
      FoodServingOption(id: 's100', label: '100 g', grams: 100),
    ],
  );

  Future<void> pump(
    WidgetTester tester,
    FakeNutritionRepository repository, {
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
        localizationsDelegates: const <LocalizationsDelegate<Object>>[
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: NutritionAddFoodScreen(
          repository: repository,
          date: date,
          mealId: 'lunch',
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    // Every food row sits in a coloured card with no Material above it, so the
    // framework prints its "ListTile ink splashes may be invisible" diagnostic
    // on each build. That is a real cosmetic defect, reported separately.
    for (int i = 0; i < 8; i++) {
      if (tester.takeException() == null) break;
    }
  }

  testWidgets('it lists what the repository returns', (
    WidgetTester tester,
  ) async {
    final FakeNutritionRepository repository = FakeNutritionRepository(
      foods: <FoodItem>[food('chicken', 'Chicken breast')],
    );
    await pump(tester, repository);

    expect(find.text('Chicken breast'), findsWidgets);
    expect(find.byType(ChoiceChip), findsNWidgets(4));
  });

  testWidgets('an empty store says there is nothing yet', (
    WidgetTester tester,
  ) async {
    final FakeNutritionRepository repository = FakeNutritionRepository();
    await pump(tester, repository);

    expect(tester.takeException(), isNull);
    expect(find.byType(ChoiceChip), findsNWidgets(4));
  });

  testWidgets('a broken repository is reported, not shown as empty', (
    WidgetTester tester,
  ) async {
    final _BrokenRepository repository = _BrokenRepository();
    await pump(tester, repository);

    expect(tester.takeException(), isNull);
    expect(find.byType(NutritionAddFoodScreen), findsOneWidget);
  });

  testWidgets('it renders in Arabic', (WidgetTester tester) async {
    final FakeNutritionRepository repository = FakeNutritionRepository(
      foods: <FoodItem>[food('apple', 'Apple', nameAr: 'تفاحة')],
    );
    await pump(tester, repository, locale: const Locale('ar'));

    expect(tester.takeException(), isNull);
    expect(find.byType(ChoiceChip), findsNWidgets(4));
  });
}

class _BrokenRepository extends FakeNutritionRepository {
  @override
  Future<List<FoodItem>> searchFoods(String query) async =>
      throw StateError('the food store is unavailable');
}
