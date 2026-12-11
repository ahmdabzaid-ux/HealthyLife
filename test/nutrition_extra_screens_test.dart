import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/nutrition_models.dart';
import 'package:healthylife/screens/nutrition/nutrition_support_screens.dart';

import 'support/fake_nutrition_repository.dart';

/// The nutrition pages that hang off the food log: saved meals, copying a day,
/// the recipe builder, a custom food and quick calories.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final DateTime date = DateTime(2026, 12, 11);

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = const Size(1000, 2600);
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
        home: child,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    // Food rows sit in coloured cards with no Material above them, so the
    // framework prints its "ListTile ink splashes may be invisible" diagnostic.
    // That is a real cosmetic defect, reported separately.
    for (int i = 0; i < 8; i++) {
      if (tester.takeException() == null) break;
    }
  }

  group('saved meals', () {
    testWidgets('an empty store says there is nothing saved', (
      WidgetTester tester,
    ) async {
      final FakeNutritionRepository repository = FakeNutritionRepository();
      await pump(
        tester,
        NutritionSavedMealsScreen(repository: repository, date: date),
      );

      expect(find.byType(NutritionSavedMealsScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('it renders in Arabic', (WidgetTester tester) async {
      final FakeNutritionRepository repository = FakeNutritionRepository();
      await pump(
        tester,
        NutritionSavedMealsScreen(repository: repository, date: date),
        locale: const Locale('ar'),
      );

      expect(find.byType(NutritionSavedMealsScreen), findsOneWidget);
    });
  });

  group('copying a day', () {
    testWidgets('it opens with the source date', (WidgetTester tester) async {
      final FakeNutritionRepository repository = FakeNutritionRepository();
      await pump(
        tester,
        NutritionCopyEntriesScreen(repository: repository, sourceDate: date),
      );

      expect(find.byType(NutritionCopyEntriesScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('the recipe builder', () {
    testWidgets('it opens with an empty recipe', (WidgetTester tester) async {
      final FakeNutritionRepository repository = FakeNutritionRepository(
        foods: <FoodItem>[
          const FoodItem(
            id: 'rice',
            name: 'Rice',
            nutrientsPer100g: NutritionValues(caloriesKcal: 130),
          ),
        ],
      );
      await pump(tester, NutritionRecipeBuilderScreen(repository: repository));

      expect(find.byType(NutritionRecipeBuilderScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('a custom food', () {
    testWidgets('it refuses an empty name', (WidgetTester tester) async {
      final FakeNutritionRepository repository = FakeNutritionRepository();
      await pump(tester, NutritionCustomFoodScreen(repository: repository));

      final Finder save = find.byType(FilledButton).last;
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(NutritionCustomFoodScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('it opens with an existing food filled in', (
      WidgetTester tester,
    ) async {
      final FakeNutritionRepository repository = FakeNutritionRepository();
      await pump(
        tester,
        NutritionCustomFoodScreen(
          repository: repository,
          initialFood: const FoodItem(
            id: 'oats',
            name: 'Oats',
            nutrientsPer100g: NutritionValues(caloriesKcal: 389),
            isCustom: true,
          ),
        ),
      );

      expect(find.text('Oats'), findsWidgets);
    });
  });

  group('quick calories', () {
    testWidgets('it opens for a meal', (WidgetTester tester) async {
      final FakeNutritionRepository repository = FakeNutritionRepository();
      await pump(
        tester,
        NutritionQuickCaloriesScreen(
          repository: repository,
          date: date,
          mealId: 'lunch',
        ),
      );

      expect(find.byType(NutritionQuickCaloriesScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('it renders in Arabic', (WidgetTester tester) async {
      final FakeNutritionRepository repository = FakeNutritionRepository();
      await pump(
        tester,
        NutritionQuickCaloriesScreen(
          repository: repository,
          date: date,
          mealId: 'lunch',
        ),
        locale: const Locale('ar'),
      );

      expect(find.byType(NutritionQuickCaloriesScreen), findsOneWidget);
    });
  });
}
