import 'package:flutter_test/flutter_test.dart';

import 'package:healthylife/models/nutrition_models.dart';

const NutritionValues _per100g = NutritionValues(
  caloriesKcal: 165,
  proteinG: 31,
  carbsG: 0,
  fatG: 3.6,
  fiberG: 1.2,
  sugarG: 0.5,
  sodiumMg: 74,
  saturatedFatG: 1,
);

void main() {
  group('date keys', () {
    test('the day key drops the time and pads the date', () {
      expect(nutritionDateOnly(DateTime(2026, 12, 6, 23, 59)), DateTime(2026, 12, 6));
      expect(nutritionDateKey(DateTime(2026, 1, 5)), '2026-01-05');
      expect(nutritionDateKey(DateTime(2026, 12, 6, 18, 30)), '2026-12-06');
    });
  });

  group('NutritionValues', () {
    test('scaling touches every known value and keeps the missing ones', () {
      const NutritionValues partial = NutritionValues(
        caloriesKcal: 100,
        proteinG: 10,
      );

      final NutritionValues doubled = partial.scale(2);
      expect(doubled.caloriesKcal, 200);
      expect(doubled.proteinG, 20);
      expect(doubled.carbsG, isNull);
      expect(doubled.fatG, isNull);
      expect(doubled.sodiumMg, isNull);
    });

    test('scaling by zero gives zero, not null', () {
      final NutritionValues zero = _per100g.scale(0);
      expect(zero.caloriesKcal, 0);
      expect(zero.proteinG, 0);
      expect(zero.saturatedFatG, 0);
    });

    test('a serving is the per-100 g values times grams times quantity', () {
      final NutritionValues one = NutritionValues.fromPer100g(
        _per100g,
        150,
        1,
      );
      expect(one.caloriesKcal, closeTo(247.5, 0.001));
      expect(one.proteinG, closeTo(46.5, 0.001));

      final NutritionValues two = NutritionValues.fromPer100g(
        _per100g,
        150,
        2,
      );
      expect(two.caloriesKcal, closeTo(495, 0.001));
    });

    test('a zero-gram serving is zero calories, not a missing value', () {
      final NutritionValues empty = NutritionValues.fromPer100g(
        _per100g,
        0,
        1,
      );
      expect(empty.caloriesKcal, 0);
      expect(empty.proteinG, 0);
    });

    test('a huge quantity stays a plain multiplication', () {
      final NutritionValues huge = NutritionValues.fromPer100g(
        _per100g,
        100,
        1000,
      );
      expect(huge.caloriesKcal, closeTo(165000, 0.001));
    });

    test('sumKnown adds what is there and ignores what is missing', () {
      const List<NutritionValues> values = <NutritionValues>[
        NutritionValues(caloriesKcal: 100),
        NutritionValues(caloriesKcal: 250),
        NutritionValues(proteinG: 10),
      ];

      expect(
        NutritionValues.sumKnown(values, (NutritionValues v) => v.caloriesKcal),
        350,
      );
      expect(
        NutritionValues.sumKnown(values, (NutritionValues v) => v.proteinG),
        10,
      );
      expect(
        NutritionValues.sumKnown(values, (NutritionValues v) => v.fatG),
        isNull,
      );
      expect(
        NutritionValues.sumKnown(
          const <NutritionValues>[],
          (NutritionValues v) => v.caloriesKcal,
        ),
        isNull,
      );
    });

    test('countMissing counts the gaps', () {
      const List<NutritionValues> values = <NutritionValues>[
        NutritionValues(caloriesKcal: 100),
        NutritionValues(proteinG: 10),
        NutritionValues(caloriesKcal: 50),
      ];

      expect(
        NutritionValues.countMissing(
          values,
          (NutritionValues v) => v.caloriesKcal,
        ),
        1,
      );
      expect(
        NutritionValues.countMissing(values, (NutritionValues v) => v.fatG),
        3,
      );
    });

    test('progress is capped and never divides by zero', () {
      expect(NutritionValues.safeProgress(null, 2000), 0);
      expect(NutritionValues.safeProgress(1000, null), 0);
      expect(NutritionValues.safeProgress(1000, 0), 0);
      expect(NutritionValues.safeProgress(1000, -500), 0);
      expect(NutritionValues.safeProgress(1000, 2000), 0.5);
      expect(NutritionValues.safeProgress(2500, 2000), 1);
      expect(NutritionValues.safeProgress(0, 2000), 0);
    });

    test('roundToOne keeps one decimal', () {
      expect(NutritionValues.roundToOne(1.24), 1.2);
      expect(NutritionValues.roundToOne(1.26), 1.3);
      expect(NutritionValues.roundToOne(2), 2);
      expect(NutritionValues.roundToOne(0), 0);
    });

    test('a quantity never drops below a hundredth', () {
      expect(NutritionValues.clampQuantity(0), 0.01);
      expect(NutritionValues.clampQuantity(-5), 0.01);
      expect(NutritionValues.clampQuantity(0.01), 0.01);
      expect(NutritionValues.clampQuantity(2.5), 2.5);
      // No upper limit today: the field is expected to guard its own range.
      expect(NutritionValues.clampQuantity(1000000), 1000000);
    });

    test('survives a round trip through JSON', () {
      final NutritionValues back = NutritionValues.fromJson(_per100g.toJson());
      expect(back.caloriesKcal, 165);
      expect(back.proteinG, 31);
      expect(back.carbsG, 0);
      expect(back.fatG, 3.6);
      expect(back.sodiumMg, 74);
    });

    test('an empty JSON object reads as all-missing values', () {
      final NutritionValues back = NutritionValues.fromJson(
        <String, dynamic>{},
      );
      expect(back.caloriesKcal, isNull);
      expect(back.proteinG, isNull);
    });

    test('whole numbers stored as int are read as doubles', () {
      final NutritionValues back = NutritionValues.fromJson(<String, dynamic>{
        'caloriesKcal': 165,
        'proteinG': 31,
      });
      expect(back.caloriesKcal, 165.0);
      expect(back.proteinG, 31.0);
    });
  });

  group('FoodItem', () {
    test('the Arabic name is used only when it is filled in', () {
      const FoodItem food = FoodItem(
        id: 'f1',
        name: 'Chicken',
        localizedName: 'دجاج',
        nutrientsPer100g: _per100g,
      );
      expect(food.nameFor('ar'), 'دجاج');
      expect(food.nameFor('en'), 'Chicken');

      const FoodItem noArabic = FoodItem(
        id: 'f2',
        name: 'Chicken',
        localizedName: '   ',
        nutrientsPer100g: _per100g,
      );
      expect(noArabic.nameFor('ar'), 'Chicken');
    });

    test('a food without servings falls back to one 100 g serving', () {
      const FoodItem food = FoodItem(
        id: 'f3',
        name: 'Rice',
        nutrientsPer100g: _per100g,
      );

      expect(food.servings, isEmpty);
      expect(food.effectiveServings.length, 1);
      expect(food.effectiveServings.first.grams, 100);
      expect(food.effectiveServings.first.label, '100 g');
    });

    test('stored servings are kept as they are', () {
      const FoodItem food = FoodItem(
        id: 'f4',
        name: 'Bread',
        nutrientsPer100g: _per100g,
        servings: <FoodServingOption>[
          FoodServingOption(id: 'slice', label: 'slice', grams: 30),
        ],
      );

      expect(food.effectiveServings.single.id, 'slice');
      expect(food.effectiveServings.single.grams, 30);
    });

    test('survives a round trip through JSON', () {
      final FoodItem food = FoodItem(
        id: 'f5',
        name: 'Oats',
        localizedName: 'شوفان',
        imageUrl: 'https://example.test/oats.png',
        source: 'user_custom',
        isCustom: true,
        servings: const <FoodServingOption>[
          FoodServingOption(id: 'cup', label: 'cup', grams: 90),
        ],
        nutrientsPer100g: _per100g,
        updatedAt: DateTime(2026, 12, 6, 10),
      );

      final FoodItem back = FoodItem.fromJson(food.toJson());
      expect(back.id, 'f5');
      expect(back.name, 'Oats');
      expect(back.localizedName, 'شوفان');
      expect(back.imageUrl, 'https://example.test/oats.png');
      expect(back.source, 'user_custom');
      expect(back.isCustom, isTrue);
      expect(back.servings.single.grams, 90);
      expect(back.nutrientsPer100g.caloriesKcal, 165);
      expect(back.updatedAt, DateTime(2026, 12, 6, 10));
    });

    test('a minimal JSON row gets safe defaults', () {
      final FoodItem back = FoodItem.fromJson(<String, dynamic>{
        'id': 'f6',
        'name': 'Water',
      });

      expect(back.source, 'unknown');
      expect(back.isCustom, isFalse);
      expect(back.servings, isEmpty);
      expect(back.localizedName, isNull);
      expect(back.updatedAt, isNull);
      expect(back.nutrientsPer100g.caloriesKcal, isNull);
    });
  });

  group('NutritionLogEntry', () {
    NutritionLogEntry entry({DateTime? deletedAt}) => NutritionLogEntry(
      id: 'e1',
      foodId: 'f1',
      foodNameSnapshot: 'Chicken',
      mealId: 'lunch',
      date: DateTime(2026, 12, 6, 13, 30),
      loggedAt: DateTime(2026, 12, 6, 13, 30),
      servingLabelSnapshot: '100 g',
      servingGrams: 100,
      quantity: 2,
      nutrientsSnapshot: _per100g,
      note: 'grilled',
      deletedAt: deletedAt,
    );

    test('a deleted entry knows it is deleted', () {
      expect(entry().isDeleted, isFalse);
      expect(entry(deletedAt: DateTime(2026, 12, 6, 14)).isDeleted, isTrue);
    });

    test('the stored date is a day key without the time', () {
      expect(entry().toJson()['date'], '2026-12-06');
    });

    test('copyWith can clear the delete mark and the note', () {
      final NutritionLogEntry deleted = entry(
        deletedAt: DateTime(2026, 12, 6, 14),
      );

      expect(deleted.copyWith(clearDeletedAt: true).isDeleted, isFalse);
      expect(deleted.copyWith().isDeleted, isTrue);
      expect(entry().copyWith(clearNote: true).note, isNull);
      expect(entry().copyWith().note, 'grilled');
      expect(entry().copyWith(note: 'fried').note, 'fried');
    });

    test('copyWith normalises the date to a day', () {
      final NutritionLogEntry moved = entry().copyWith(
        date: DateTime(2026, 12, 8, 22, 15),
      );
      expect(moved.date, DateTime(2026, 12, 8));
    });

    test('copyWith keeps the id', () {
      expect(entry().copyWith(quantity: 5).id, 'e1');
    });

    test('survives a round trip through JSON', () {
      final NutritionLogEntry back = NutritionLogEntry.fromJson(
        entry().toJson(),
      );
      expect(back.id, 'e1');
      expect(back.foodId, 'f1');
      expect(back.foodNameSnapshot, 'Chicken');
      expect(back.mealId, 'lunch');
      expect(back.date, DateTime(2026, 12, 6));
      expect(back.servingGrams, 100);
      expect(back.quantity, 2);
      expect(back.note, 'grilled');
      expect(back.isQuickCalories, isFalse);
      expect(back.isDeleted, isFalse);
    });

    test('a minimal JSON row gets safe defaults', () {
      final NutritionLogEntry back = NutritionLogEntry.fromJson(
        <String, dynamic>{
          'id': 'e2',
          'date': '2026-12-06',
          'loggedAt': '2026-12-06T13:30:00.000',
        },
      );

      expect(back.foodNameSnapshot, 'Food entry');
      expect(back.mealId, 'snacks');
      expect(back.servingLabelSnapshot, '—');
      expect(back.servingGrams, 0);
      expect(back.quantity, 1);
      expect(back.isQuickCalories, isFalse);
      expect(back.note, isNull);
      expect(back.photoPath, isNull);
      expect(back.deletedAt, isNull);
    });
  });

  group('NutritionTargets', () {
    test('grams mode returns the stored grams', () {
      final NutritionTargets targets = NutritionTargets(
        effectiveFrom: DateTime(2026, 12, 6),
        caloriesKcal: 2000,
        proteinG: 150,
        carbsG: 200,
        fatG: 67,
      );

      expect(targets.effectiveProteinG, 150);
      expect(targets.effectiveCarbsG, 200);
      expect(targets.effectiveFatG, 67);
    });

    test('percent mode turns the shares into grams', () {
      final NutritionTargets targets = NutritionTargets(
        effectiveFrom: DateTime(2026, 12, 6),
        caloriesKcal: 2000,
        macroTargetMode: 'percent',
        proteinPercent: 30,
        carbsPercent: 40,
        fatPercent: 30,
      );

      expect(targets.effectiveProteinG, closeTo(150, 0.001));
      expect(targets.effectiveCarbsG, closeTo(200, 0.001));
      expect(targets.effectiveFatG, closeTo(66.667, 0.01));
    });

    test('percent mode without calories falls back to grams', () {
      final NutritionTargets targets = NutritionTargets(
        effectiveFrom: DateTime(2026, 12, 6),
        proteinG: 120,
        macroTargetMode: 'percent',
        proteinPercent: 30,
      );

      expect(targets.effectiveProteinG, 120);
      expect(targets.effectiveCarbsG, isNull);
    });

    test('survives a round trip through JSON', () {
      final NutritionTargets targets = NutritionTargets(
        effectiveFrom: DateTime(2026, 12, 6),
        caloriesKcal: 2100,
        macroTargetMode: 'percent',
        proteinPercent: 25,
        carbsPercent: 45,
        fatPercent: 30,
      );

      final NutritionTargets back = NutritionTargets.fromJson(
        targets.toJson(),
      );
      expect(back.effectiveFrom, DateTime(2026, 12, 6));
      expect(back.caloriesKcal, 2100);
      expect(back.macroTargetMode, 'percent');
      expect(back.proteinPercent, 25);
      expect(back.carbsPercent, 45);
      expect(back.fatPercent, 30);
    });

    test('a JSON row without a mode is read as grams', () {
      final NutritionTargets back = NutritionTargets.fromJson(
        <String, dynamic>{'effectiveFrom': '2026-12-06'},
      );
      expect(back.macroTargetMode, 'grams');
      expect(back.caloriesKcal, isNull);
    });
  });

  group('saved meals', () {
    test('an item keeps its numbers through JSON', () {
      const SavedNutritionMealItem item = SavedNutritionMealItem(
        foodId: 'f1',
        foodName: 'Chicken',
        servingLabel: '100 g',
        servingGrams: 100,
        quantity: 2,
        nutrients: _per100g,
      );

      final SavedNutritionMealItem back = SavedNutritionMealItem.fromJson(
        item.toJson(),
      );
      expect(back.foodId, 'f1');
      expect(back.foodName, 'Chicken');
      expect(back.servingLabel, '100 g');
      expect(back.servingGrams, 100);
      expect(back.quantity, 2);
      expect(back.nutrients.caloriesKcal, 165);
    });

    test('a minimal item row gets safe defaults', () {
      final SavedNutritionMealItem back = SavedNutritionMealItem.fromJson(
        <String, dynamic>{'foodName': 'Rice'},
      );
      expect(back.servingLabel, '—');
      expect(back.servingGrams, 0);
      expect(back.quantity, 1);
      expect(back.foodId, isNull);
    });

    test('a meal keeps its items through JSON', () {
      final SavedNutritionMeal meal = SavedNutritionMeal(
        id: 'm1',
        name: 'Breakfast',
        items: const <SavedNutritionMealItem>[
          SavedNutritionMealItem(
            foodName: 'Oats',
            servingLabel: 'cup',
            servingGrams: 90,
            quantity: 1,
            nutrients: _per100g,
          ),
        ],
        createdAt: DateTime(2026, 12, 6, 8),
        isRecipe: true,
      );

      final SavedNutritionMeal back = SavedNutritionMeal.fromJson(
        meal.toJson(),
      );
      expect(back.id, 'm1');
      expect(back.name, 'Breakfast');
      expect(back.items.single.foodName, 'Oats');
      expect(back.createdAt, DateTime(2026, 12, 6, 8));
      expect(back.isRecipe, isTrue);
    });

    test('a meal row without items reads as an empty meal', () {
      final SavedNutritionMeal back = SavedNutritionMeal.fromJson(
        <String, dynamic>{
          'id': 'm2',
          'name': 'Empty',
          'createdAt': '2026-12-06T08:00:00.000',
        },
      );
      expect(back.items, isEmpty);
      expect(back.isRecipe, isFalse);
    });

    test('the last used selection survives a round trip', () {
      const NutritionFoodSelection selection = NutritionFoodSelection(
        servingId: 's100',
        quantity: 1.5,
      );

      final NutritionFoodSelection back = NutritionFoodSelection.fromJson(
        selection.toJson(),
      );
      expect(back.servingId, 's100');
      expect(back.quantity, 1.5);
    });
  });

  test('a serving option survives a round trip', () {
    const FoodServingOption serving = FoodServingOption(
      id: 'cup',
      label: 'cup',
      grams: 240,
    );

    final FoodServingOption back = FoodServingOption.fromJson(
      serving.toJson(),
    );
    expect(back.id, 'cup');
    expect(back.label, 'cup');
    expect(back.grams, 240);
  });
}
