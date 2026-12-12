import 'package:healthylife/models/nutrition_models.dart';
import 'package:healthylife/services/nutrition_repository.dart';

/// An in-memory [NutritionRepository] for widget tests.
///
/// It records what the screen asked to save, so a test can check the numbers
/// the user saw are the numbers that reached the store.
class FakeNutritionRepository implements NutritionRepository {
  FakeNutritionRepository({
    List<NutritionLogEntry> entries = const <NutritionLogEntry>[],
    List<FoodItem> foods = const <FoodItem>[],
    List<FoodItem> favorites = const <FoodItem>[],
    List<SavedNutritionMeal> meals = const <SavedNutritionMeal>[],
    this.targets,
  }) : entries = List<NutritionLogEntry>.of(entries),
       foods = List<FoodItem>.of(foods),
       favorites = List<FoodItem>.of(favorites),
       savedMeals = List<SavedNutritionMeal>.of(meals);

  final List<NutritionLogEntry> entries;
  final List<FoodItem> foods;
  final List<FoodItem> favorites;
  final List<SavedNutritionMeal> savedMeals;
  NutritionTargets? targets;

  /// The day's plan, when a test wants one to start with.
  NutritionDayPlan? plan;
  int plansGenerated = 0;
  final List<String> eatenChanges = <String>[];

  /// What the screen saved, in call order.
  final List<NutritionLogEntry> added = <NutritionLogEntry>[];
  NutritionLogEntry? updated;
  final List<double> addedQuickCalories = <double>[];

  /// Makes the next save throw, so the error path can be tested.
  bool failOnSave = false;

  void _checkSave() {
    if (failOnSave) throw StateError('the store is unavailable');
  }

  @override
  Future<List<FoodItem>> searchFoods(String query) async => foods;

  @override
  Future<FoodItem?> getFoodById(String foodId) async {
    for (final FoodItem food in foods) {
      if (food.id == foodId) return food;
    }
    return null;
  }

  @override
  Future<List<FoodItem>> getRecentFoods({int limit = 20}) async =>
      foods.take(limit).toList();

  @override
  Future<List<FoodItem>> getFavoriteFoods() async =>
      List<FoodItem>.of(favorites);

  @override
  Future<List<FoodItem>> getCustomFoods() async =>
      foods.where((FoodItem food) => food.isCustom).toList();

  @override
  Future<void> setFavorite(FoodItem food, bool favorite) async {
    if (favorite) {
      if (!favorites.any((FoodItem item) => item.id == food.id)) {
        favorites.add(food);
      }
    } else {
      favorites.removeWhere((FoodItem item) => item.id == food.id);
    }
  }

  @override
  Future<List<NutritionLogEntry>> getEntriesForDate(DateTime date) async =>
      entries
          .where(
            (NutritionLogEntry entry) =>
                !entry.isDeleted &&
                nutritionDateKey(entry.date) == nutritionDateKey(date),
          )
          .toList();

  @override
  Future<List<NutritionLogEntry>> getEntriesBetween(
    DateTime startInclusive,
    DateTime endExclusive,
  ) async => entries
      .where(
        (NutritionLogEntry entry) =>
            !entry.isDeleted &&
            !entry.date.isBefore(nutritionDateOnly(startInclusive)) &&
            entry.date.isBefore(nutritionDateOnly(endExclusive)),
      )
      .toList();

  @override
  Future<List<NutritionLogEntry>> getRecentlyDeletedEntries() async =>
      entries.where((NutritionLogEntry entry) => entry.isDeleted).toList();

  @override
  Future<NutritionLogEntry> addFoodEntry({
    required FoodItem food,
    required FoodServingOption serving,
    required double quantity,
    required String mealId,
    required DateTime date,
  }) async {
    _checkSave();
    final NutritionLogEntry entry = NutritionLogEntry(
      id: 'added_${added.length}',
      foodId: food.id,
      foodNameSnapshot: food.name,
      mealId: mealId,
      date: nutritionDateOnly(date),
      loggedAt: DateTime.now(),
      servingLabelSnapshot: serving.label,
      servingGrams: serving.grams,
      quantity: quantity,
      nutrientsSnapshot: NutritionValues.fromPer100g(
        food.nutrientsPer100g,
        serving.grams,
        quantity,
      ),
    );
    added.add(entry);
    entries.add(entry);
    return entry;
  }

  @override
  Future<NutritionLogEntry> addQuickCalories({
    required double caloriesKcal,
    required String mealId,
    required DateTime date,
    String? note,
    String? photoPath,
  }) async {
    _checkSave();
    addedQuickCalories.add(caloriesKcal);
    final NutritionLogEntry entry = NutritionLogEntry(
      id: 'quick_${addedQuickCalories.length}',
      foodNameSnapshot: note ?? 'Quick Add Calories',
      mealId: mealId,
      date: nutritionDateOnly(date),
      loggedAt: DateTime.now(),
      servingLabelSnapshot: '1 entry',
      servingGrams: 0,
      quantity: 1,
      nutrientsSnapshot: NutritionValues(caloriesKcal: caloriesKcal),
      isQuickCalories: true,
      note: note,
      photoPath: photoPath,
    );
    entries.add(entry);
    return entry;
  }

  @override
  Future<NutritionLogEntry> addPhotoEntry({
    required String mealId,
    required DateTime date,
    required String photoPath,
  }) async {
    _checkSave();
    final NutritionLogEntry entry = NutritionLogEntry(
      id: 'photo_${entries.length}',
      foodNameSnapshot: 'Photo meal',
      mealId: mealId,
      date: nutritionDateOnly(date),
      loggedAt: DateTime.now(),
      servingLabelSnapshot: '1 entry',
      servingGrams: 0,
      quantity: 1,
      nutrientsSnapshot: const NutritionValues(),
      photoPath: photoPath,
    );
    entries.add(entry);
    return entry;
  }

  @override
  Future<void> updateEntry(NutritionLogEntry entry) async {
    _checkSave();
    updated = entry;
    final int index = entries.indexWhere(
      (NutritionLogEntry item) => item.id == entry.id,
    );
    if (index >= 0) entries[index] = entry;
  }

  @override
  Future<void> deleteEntry(String entryId) async {
    final int index = entries.indexWhere(
      (NutritionLogEntry item) => item.id == entryId,
    );
    if (index >= 0) {
      entries[index] = entries[index].copyWith(deletedAt: DateTime.now());
    }
  }

  @override
  Future<void> restoreEntry(String entryId) async {
    final int index = entries.indexWhere(
      (NutritionLogEntry item) => item.id == entryId,
    );
    if (index >= 0) {
      entries[index] = entries[index].copyWith(clearDeletedAt: true);
    }
  }

  @override
  Future<NutritionTargets> getTargetsForDate(DateTime date) async =>
      targets ?? NutritionTargets(effectiveFrom: DateTime(2000));

  @override
  Future<void> saveTargets(NutritionTargets targets) async {
    _checkSave();
    this.targets = targets;
  }

  @override
  Future<NutritionDayPlan?> getMealPlan(DateTime date) async {
    final NutritionDayPlan? stored = plan;
    if (stored == null) return null;
    final Set<String> eaten = <String>{
      for (final NutritionLogEntry entry in entries)
        if (!entry.isDeleted && entry.foodId != null)
          planEatenKey(entry.mealId, entry.foodId),
    };
    final double consumed = entries
        .where(
          (NutritionLogEntry entry) =>
              !entry.isDeleted &&
              nutritionDateKey(entry.date) == nutritionDateKey(date),
        )
        .fold<double>(
          0,
          (double sum, NutritionLogEntry entry) =>
              sum + (entry.nutrientsSnapshot.caloriesKcal ?? 0),
        );
    return stored.withProgress(eatenKeys: eaten, consumedCalories: consumed);
  }

  @override
  Future<NutritionDayPlan> generateMealPlan(DateTime date) async {
    _checkSave();
    plansGenerated++;
    final NutritionDayPlan next = NutritionDayPlan(
      id: 'plan_$plansGenerated',
      createdAt: DateTime.now(),
      targetCaloriesKcal: targets?.caloriesKcal ?? 0,
      meals: <NutritionPlanMeal>[
        NutritionPlanMeal(
          mealId: 'breakfast',
          items: <NutritionPlanItem>[
            for (final FoodItem food in foods)
              NutritionPlanItem(
                id: 'item_${food.id}',
                foodId: food.id,
                foodName: food.name,
                localizedName: food.localizedName,
                quantityInGrams: 100,
                caloriesKcal: food.nutrientsPer100g.caloriesKcal ?? 0,
              ),
          ],
        ),
      ],
    );
    plan = next;
    return next;
  }

  @override
  Future<NutritionDayPlan> setMealPlanItemEaten({
    required DateTime date,
    required String itemId,
    required bool isEaten,
  }) async {
    _checkSave();
    eatenChanges.add('$itemId:$isEaten');
    final NutritionDayPlan? stored = plan;
    if (stored == null) throw StateError('no plan');

    NutritionPlanItem? dish;
    String? mealId;
    for (final NutritionPlanMeal meal in stored.meals) {
      for (final NutritionPlanItem item in meal.items) {
        if (item.id == itemId) {
          dish = item;
          mealId = meal.mealId;
        }
      }
    }
    if (dish == null || mealId == null) throw StateError('no such dish');

    // The same rule the real repository follows: the eaten flag comes from the
    // day's entries, so marking a dish writes one and unmarking removes it.
    entries.removeWhere(
      (NutritionLogEntry entry) =>
          entry.mealId == mealId && entry.foodId == dish!.foodId,
    );
    if (isEaten) {
      entries.add(
        NutritionLogEntry(
          id: 'plan_${dish.id}',
          foodId: dish.foodId,
          foodNameSnapshot: dish.foodName,
          mealId: mealId,
          date: nutritionDateOnly(date),
          loggedAt: DateTime.now(),
          servingLabelSnapshot: '${dish.quantityInGrams.round()} g',
          servingGrams: dish.quantityInGrams,
          quantity: 1,
          nutrientsSnapshot: NutritionValues(caloriesKcal: dish.caloriesKcal),
        ),
      );
    }
    return (await getMealPlan(date))!;
  }

  @override
  Future<FoodItem> saveCustomFood(FoodItem food) async {
    _checkSave();
    foods.add(food);
    return food;
  }

  @override
  Future<void> deleteCustomFood(String foodId) async {
    foods.removeWhere((FoodItem food) => food.id == foodId);
    favorites.removeWhere((FoodItem food) => food.id == foodId);
  }

  @override
  Future<NutritionFoodSelection?> getLastUsedSelection(String foodId) async =>
      null;

  @override
  Future<void> saveLastUsedSelection({
    required String foodId,
    required String servingId,
    required double quantity,
  }) async {}

  @override
  Future<List<SavedNutritionMeal>> getSavedMeals() async =>
      List<SavedNutritionMeal>.of(savedMeals);

  @override
  Future<SavedNutritionMeal> saveMealTemplate({
    required String name,
    required DateTime sourceDate,
    required String sourceMealId,
    bool isRecipe = false,
  }) async {
    _checkSave();
    final List<NutritionLogEntry> source = entries
        .where(
          (NutritionLogEntry entry) =>
              entry.mealId == sourceMealId &&
              !entry.isDeleted &&
              nutritionDateKey(entry.date) == nutritionDateKey(sourceDate),
        )
        .toList();
    if (source.isEmpty) throw StateError('There are no entries to save.');
    final SavedNutritionMeal meal = SavedNutritionMeal(
      id: 'meal_${savedMeals.length}',
      name: name,
      items: source
          .map(
            (NutritionLogEntry entry) => SavedNutritionMealItem(
              foodId: entry.foodId,
              foodName: entry.foodNameSnapshot,
              servingLabel: entry.servingLabelSnapshot,
              servingGrams: entry.servingGrams,
              quantity: entry.quantity,
              nutrients: entry.nutrientsSnapshot,
            ),
          )
          .toList(),
      createdAt: DateTime.now(),
      isRecipe: isRecipe,
    );
    savedMeals.add(meal);
    return meal;
  }

  @override
  Future<SavedNutritionMeal> createSavedMeal({
    required String name,
    required List<SavedNutritionMealItem> items,
    bool isRecipe = false,
  }) async {
    _checkSave();
    if (name.trim().isEmpty || items.isEmpty) {
      throw ArgumentError('A name and at least one item are required.');
    }
    final SavedNutritionMeal meal = SavedNutritionMeal(
      id: 'meal_${savedMeals.length}',
      name: name,
      items: items,
      createdAt: DateTime.now(),
      isRecipe: isRecipe,
    );
    savedMeals.add(meal);
    return meal;
  }

  @override
  Future<void> deleteSavedMeal(String savedMealId) async {
    savedMeals.removeWhere((SavedNutritionMeal meal) => meal.id == savedMealId);
  }

  @override
  Future<void> logSavedMeal({
    required String savedMealId,
    required DateTime date,
    required String mealId,
  }) async {
    _checkSave();
    final SavedNutritionMeal meal = savedMeals.firstWhere(
      (SavedNutritionMeal item) => item.id == savedMealId,
    );
    for (final SavedNutritionMealItem item in meal.items) {
      entries.add(
        NutritionLogEntry(
          id: 'logged_${entries.length}',
          foodId: item.foodId,
          foodNameSnapshot: item.foodName,
          mealId: mealId,
          date: nutritionDateOnly(date),
          loggedAt: DateTime.now(),
          servingLabelSnapshot: item.servingLabel,
          servingGrams: item.servingGrams,
          quantity: item.quantity,
          nutrientsSnapshot: item.nutrients,
        ),
      );
    }
  }

  @override
  Future<int> copyMeal({
    required DateTime sourceDate,
    required String sourceMealId,
    required DateTime destinationDate,
    String? destinationMealId,
  }) async {
    final List<NutritionLogEntry> source = entries
        .where(
          (NutritionLogEntry entry) =>
              entry.mealId == sourceMealId &&
              !entry.isDeleted &&
              nutritionDateKey(entry.date) == nutritionDateKey(sourceDate),
        )
        .toList();
    for (final NutritionLogEntry entry in source) {
      entries.add(
        entry.copyWith(
          date: destinationDate,
          mealId: destinationMealId ?? entry.mealId,
        ),
      );
    }
    return source.length;
  }

  @override
  Future<int> copyDay({
    required DateTime sourceDate,
    required DateTime destinationDate,
    Set<String>? mealIds,
  }) async {
    final List<NutritionLogEntry> source = entries
        .where(
          (NutritionLogEntry entry) =>
              !entry.isDeleted &&
              nutritionDateKey(entry.date) == nutritionDateKey(sourceDate) &&
              (mealIds == null || mealIds.contains(entry.mealId)),
        )
        .toList();
    for (final NutritionLogEntry entry in source) {
      entries.add(entry.copyWith(date: destinationDate));
    }
    return source.length;
  }

  @override
  Future<String> exportNutritionData() async => '{"scope":"fake"}';

  @override
  Future<void> deleteAllNutritionData() async {
    entries.clear();
    foods.clear();
    favorites.clear();
    savedMeals.clear();
  }
}
