import '../models/nutrition_models.dart';

/// Data boundary for Nutrition. Screens depend on this contract, never on
/// SharedPreferences or a particular database implementation.
///
/// The backend contract (see `services/api/api_routes.dart`):
/// - `GET  /foodsearch?query=` and `GET /foods/{id}` for the catalogue
/// - `POST /nutrition/meal-plan/generate`, `GET /nutrition/meal-plan`
/// - `PUT  /nutrition/meal-plan/items/{id}/eaten` `{eaten}`
///
/// The AI service (`aiBaseUrl` in [ApiRoutes]) adds `POST /food/predict`, which
/// takes a photo with `portion_multiplier` (0.25 - 4) and an optional
/// `dish_id_override` and returns `{dish, confidence, grams, calories}`. A
/// remote implementation of this interface is where that call belongs.
abstract class NutritionRepository {
  Future<List<FoodItem>> searchFoods(String query);
  Future<FoodItem?> getFoodById(String foodId);
  Future<List<FoodItem>> getRecentFoods({int limit = 20});
  Future<List<FoodItem>> getFavoriteFoods();
  Future<List<FoodItem>> getCustomFoods();
  Future<void> setFavorite(FoodItem food, bool favorite);

  Future<List<NutritionLogEntry>> getEntriesForDate(DateTime date);
  Future<List<NutritionLogEntry>> getEntriesBetween(
    DateTime startInclusive,
    DateTime endExclusive,
  );
  Future<List<NutritionLogEntry>> getRecentlyDeletedEntries();
  Future<NutritionLogEntry> addFoodEntry({
    required FoodItem food,
    required FoodServingOption serving,
    required double quantity,
    required String mealId,
    required DateTime date,
  });
  Future<NutritionLogEntry> addQuickCalories({
    required double caloriesKcal,
    required String mealId,
    required DateTime date,
    String? note,
    String? photoPath,
  });

  /// Saves a meal from a photo straight away, with the calories still unknown
  /// until the photo analyzer reads the picture.
  Future<NutritionLogEntry> addPhotoEntry({
    required String mealId,
    required DateTime date,
    required String photoPath,
  });
  Future<void> updateEntry(NutritionLogEntry entry);
  Future<void> deleteEntry(String entryId);
  Future<void> restoreEntry(String entryId);

  Future<NutritionTargets> getTargetsForDate(DateTime date);
  Future<void> saveTargets(NutritionTargets targets);

  Future<FoodItem> saveCustomFood(FoodItem food);
  Future<void> deleteCustomFood(String foodId);
  Future<NutritionFoodSelection?> getLastUsedSelection(String foodId);
  Future<void> saveLastUsedSelection({
    required String foodId,
    required String servingId,
    required double quantity,
  });

  Future<List<SavedNutritionMeal>> getSavedMeals();
  Future<SavedNutritionMeal> saveMealTemplate({
    required String name,
    required DateTime sourceDate,
    required String sourceMealId,
    bool isRecipe = false,
  });
  Future<SavedNutritionMeal> createSavedMeal({
    required String name,
    required List<SavedNutritionMealItem> items,
    bool isRecipe = false,
  });
  Future<void> deleteSavedMeal(String savedMealId);
  Future<void> logSavedMeal({
    required String savedMealId,
    required DateTime date,
    required String mealId,
  });
  Future<int> copyMeal({
    required DateTime sourceDate,
    required String sourceMealId,
    required DateTime destinationDate,
    String? destinationMealId,
  });
  Future<int> copyDay({
    required DateTime sourceDate,
    required DateTime destinationDate,
    Set<String>? mealIds,
  });

  Future<String> exportNutritionData();
  Future<void> deleteAllNutritionData();
}
