import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/nutrition_models.dart';
import 'package:healthylife/services/local_nutrition_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

FoodItem _food({String id = 'food_1'}) => FoodItem(
      id: id,
      name: 'Chicken Breast',
      nutrientsPer100g: const NutritionValues(caloriesKcal: 165, proteinG: 31, carbsG: 0, fatG: 3.6),
      servings: const <FoodServingOption>[FoodServingOption(id: 's100', label: '100 g', grams: 100)],
      isCustom: true,
      source: 'user_custom',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('two entries saved at the same moment both survive', () async {
    final repository = LocalNutritionRepository(storageScope: 'race');
    final date = DateTime.now();
    await Future.wait(<Future<Object>>[
      repository.addQuickCalories(caloriesKcal: 100, mealId: 'breakfast', date: date),
      repository.addQuickCalories(caloriesKcal: 150, mealId: 'breakfast', date: date),
    ]);
    final entries = await repository.getEntriesForDate(date);
    expect(entries.length, 2);
    expect(entries.map((entry) => entry.nutrientsSnapshot.caloriesKcal).toSet(), <double>{100, 150});
  });

  test('a food entry and a quick entry saved together both survive', () async {
    final repository = LocalNutritionRepository(storageScope: 'race_mixed');
    final date = DateTime.now();
    final food = _food();
    await repository.saveCustomFood(food);
    await Future.wait(<Future<Object>>[
      repository.addFoodEntry(food: food, serving: food.effectiveServings.first, quantity: 1, mealId: 'lunch', date: date),
      repository.addQuickCalories(caloriesKcal: 250, mealId: 'lunch', date: date),
    ]);
    final entries = await repository.getEntriesForDate(date);
    expect(entries.length, 2);
    expect(entries.where((entry) => entry.isQuickCalories).length, 1);
  });

  test('a quick-calorie entry keeps its calories through a saved meal', () async {
    final repository = LocalNutritionRepository(storageScope: 'quick_chain');
    final today = DateTime.now();
    await repository.addQuickCalories(caloriesKcal: 300, mealId: 'breakfast', date: today);
    final meal = await repository.saveMealTemplate(name: 'Saved', sourceDate: today, sourceMealId: 'breakfast');
    expect(meal.items.single.servingGrams, 100);

    final yesterday = DateTime(today.year, today.month, today.day - 1);
    await repository.logSavedMeal(savedMealId: meal.id, date: yesterday, mealId: 'lunch');
    final logged = (await repository.getEntriesForDate(yesterday)).single;
    expect(logged.nutrientsSnapshot.caloriesKcal, 300);
    expect(logged.servingGrams, 100);
    // The edit screen rebuilds per-100 g values from this factor; it must not be zero.
    final factor = logged.servingGrams * logged.quantity / 100;
    expect(factor, greaterThan(0));
    expect(logged.nutrientsSnapshot.caloriesKcal! / factor, 300);
  });
}
