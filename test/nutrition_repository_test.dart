import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/nutrition_models.dart';
import 'package:healthylife/services/local_nutrition_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/services/storage/secure_store.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';

FoodItem _food({String id = 'food_1'}) => FoodItem(
  id: id,
  name: 'Chicken Breast',
  nutrientsPer100g: const NutritionValues(
    caloriesKcal: 165,
    proteinG: 31,
    carbsG: 0,
    fatG: 3.6,
  ),
  servings: const <FoodServingOption>[
    FoodServingOption(id: 's100', label: '100 g', grams: 100),
  ],
  isCustom: true,
  source: 'user_custom',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
  });

  test('two entries saved at the same moment both survive', () async {
    final repository = LocalNutritionRepository(storageScope: 'race');
    final date = DateTime.now();
    await Future.wait(<Future<Object>>[
      repository.addQuickCalories(
        caloriesKcal: 100,
        mealId: 'breakfast',
        date: date,
      ),
      repository.addQuickCalories(
        caloriesKcal: 150,
        mealId: 'breakfast',
        date: date,
      ),
    ]);
    final entries = await repository.getEntriesForDate(date);
    expect(entries.length, 2);
    expect(
      entries.map((entry) => entry.nutrientsSnapshot.caloriesKcal).toSet(),
      <double>{100, 150},
    );
  });

  test('a food entry and a quick entry saved together both survive', () async {
    final repository = LocalNutritionRepository(storageScope: 'race_mixed');
    final date = DateTime.now();
    final food = _food();
    await repository.saveCustomFood(food);
    await Future.wait(<Future<Object>>[
      repository.addFoodEntry(
        food: food,
        serving: food.effectiveServings.first,
        quantity: 1,
        mealId: 'lunch',
        date: date,
      ),
      repository.addQuickCalories(
        caloriesKcal: 250,
        mealId: 'lunch',
        date: date,
      ),
    ]);
    final entries = await repository.getEntriesForDate(date);
    expect(entries.length, 2);
    expect(entries.where((entry) => entry.isQuickCalories).length, 1);
  });

  test(
    'a quick-calorie entry keeps its calories through a saved meal',
    () async {
      final repository = LocalNutritionRepository(storageScope: 'quick_chain');
      final today = DateTime.now();
      await repository.addQuickCalories(
        caloriesKcal: 300,
        mealId: 'breakfast',
        date: today,
      );
      final meal = await repository.saveMealTemplate(
        name: 'Saved',
        sourceDate: today,
        sourceMealId: 'breakfast',
      );
      expect(meal.items.single.servingGrams, 100);

      final yesterday = DateTime(today.year, today.month, today.day - 1);
      await repository.logSavedMeal(
        savedMealId: meal.id,
        date: yesterday,
        mealId: 'lunch',
      );
      final logged = (await repository.getEntriesForDate(yesterday)).single;
      expect(logged.nutrientsSnapshot.caloriesKcal, 300);
      expect(logged.servingGrams, 100);
      // The edit screen rebuilds per-100 g values from this factor; it must not be zero.
      final factor = logged.servingGrams * logged.quantity / 100;
      expect(factor, greaterThan(0));
      expect(logged.nutrientsSnapshot.caloriesKcal! / factor, 300);
    },
  );

  test('editing a custom food keeps the serving already stored', () async {
    final repository = LocalNutritionRepository(storageScope: 'custom_edit');
    const NutritionValues nutrients = NutritionValues(
      caloriesKcal: 380,
      proteinG: 13,
      carbsG: 60,
      fatG: 7,
    );
    final FoodItem original = FoodItem(
      id: 'custom_food_1',
      name: 'Oats bowl',
      nutrientsPer100g: nutrients,
      servings: const <FoodServingOption>[
        FoodServingOption(id: 's250', label: '1 bowl', grams: 250),
      ],
      isCustom: true,
      source: 'user_custom',
    );
    await repository.saveCustomFood(original);

    // The edit form opens without the stored serving and saves its 100 g default.
    final FoodItem edited = await repository.saveCustomFood(
      FoodItem(
        id: original.id,
        name: 'Oats bowl (edited)',
        nutrientsPer100g: nutrients,
        servings: const <FoodServingOption>[
          FoodServingOption(id: 's100', label: '100 g', grams: 100),
        ],
        isCustom: true,
        source: 'user_custom',
      ),
    );

    expect(edited.servings.single.grams, 250);
    final FoodItem? stored = await repository.getFoodById(original.id);
    expect(stored, isNotNull);
    expect(stored!.servings.single.grams, 250);
    expect(stored.name, 'Oats bowl (edited)');
  });

  test('a serving the user really changed is saved', () async {
    final repository = LocalNutritionRepository(storageScope: 'custom_edit_2');
    const NutritionValues nutrients = NutritionValues(
      caloriesKcal: 120,
      proteinG: 2,
      carbsG: 25,
      fatG: 1,
    );
    final FoodItem original = FoodItem(
      id: 'custom_food_2',
      name: 'Rice',
      nutrientsPer100g: nutrients,
      servings: const <FoodServingOption>[
        FoodServingOption(id: 's250', label: '1 cup', grams: 250),
      ],
      isCustom: true,
      source: 'user_custom',
    );
    await repository.saveCustomFood(original);

    final FoodItem edited = await repository.saveCustomFood(
      FoodItem(
        id: original.id,
        name: 'Rice',
        nutrientsPer100g: nutrients,
        servings: const <FoodServingOption>[
          FoodServingOption(id: 's80', label: 'small cup', grams: 80),
        ],
        isCustom: true,
        source: 'user_custom',
      ),
    );

    expect(edited.servings.single.grams, 80);
  });

  test('a new custom food keeps the serving it was created with', () async {
    final repository = LocalNutritionRepository(storageScope: 'custom_edit_3');
    final FoodItem created = await repository.saveCustomFood(
      FoodItem(
        id: '',
        name: 'Yoghurt',
        nutrientsPer100g: const NutritionValues(
          caloriesKcal: 60,
          proteinG: 4,
          carbsG: 6,
          fatG: 2,
        ),
        servings: const <FoodServingOption>[
          FoodServingOption(id: 's100', label: '100 g', grams: 100),
        ],
        isCustom: true,
        source: 'user_custom',
      ),
    );

    expect(created.servings.single.grams, 100);
    expect(created.id, isNotEmpty);
  });
}
