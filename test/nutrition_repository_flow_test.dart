import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/nutrition_models.dart';
import 'package:healthylife/services/local_nutrition_repository.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

const NutritionValues _per100g = NutritionValues(
  caloriesKcal: 165,
  proteinG: 31,
  carbsG: 0,
  fatG: 3.6,
);

const FoodServingOption _serving = FoodServingOption(
  id: 's100',
  label: '100 g',
  grams: 100,
);

FoodItem _food({
  String id = 'food_1',
  String name = 'Chicken Breast',
  String? localizedName,
  bool isCustom = true,
  DateTime? updatedAt,
}) => FoodItem(
  id: id,
  name: name,
  localizedName: localizedName,
  nutrientsPer100g: _per100g,
  servings: const <FoodServingOption>[_serving],
  isCustom: isCustom,
  source: isCustom ? 'user_custom' : 'api',
  updatedAt: updatedAt,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalNutritionRepository repository;
  final DateTime day = DateTime(2026, 12, 6);
  final DateTime nextDay = DateTime(2026, 12, 7);

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    repository = LocalNutritionRepository(storageScope: 'flow');
  });

  group('entries', () {
    test('a food entry keeps its numbers and its day', () async {
      final NutritionLogEntry entry = await repository.addFoodEntry(
        food: _food(),
        serving: _serving,
        quantity: 2,
        mealId: 'lunch',
        date: DateTime(2026, 12, 6, 21, 40),
      );

      expect(entry.foodId, 'food_1');
      expect(entry.foodNameSnapshot, 'Chicken Breast');
      expect(entry.mealId, 'lunch');
      expect(entry.date, day);
      expect(entry.servingLabelSnapshot, '100 g');
      expect(entry.servingGrams, 100);
      expect(entry.quantity, 2);
      expect(entry.nutrientsSnapshot.caloriesKcal, closeTo(330, 0.001));
      expect(entry.nutrientsSnapshot.proteinG, closeTo(62, 0.001));

      final List<NutritionLogEntry> forDay = await repository.getEntriesForDate(
        day,
      );
      expect(forDay.length, 1);
      expect(forDay.single.id, entry.id);
    });

    test('a quantity of zero or less is stored as one hundredth', () async {
      final NutritionLogEntry zero = await repository.addFoodEntry(
        food: _food(),
        serving: _serving,
        quantity: 0,
        mealId: 'lunch',
        date: day,
      );
      expect(zero.quantity, 0.01);
      expect(zero.nutrientsSnapshot.caloriesKcal, closeTo(1.65, 0.0001));

      final NutritionLogEntry negative = await repository.addFoodEntry(
        food: _food(),
        serving: _serving,
        quantity: -3,
        mealId: 'lunch',
        date: day,
      );
      expect(negative.quantity, 0.01);
    });

    test('quick calories of zero or less are refused', () async {
      await expectLater(
        repository.addQuickCalories(
          caloriesKcal: 0,
          mealId: 'snacks',
          date: day,
        ),
        throwsArgumentError,
      );
      await expectLater(
        repository.addQuickCalories(
          caloriesKcal: -100,
          mealId: 'snacks',
          date: day,
        ),
        throwsArgumentError,
      );

      expect(await repository.getEntriesForDate(day), isEmpty);
    });

    test('a quick entry without a note gets the standard name', () async {
      final NutritionLogEntry entry = await repository.addQuickCalories(
        caloriesKcal: 250,
        mealId: 'snacks',
        date: day,
        note: '   ',
      );

      expect(entry.foodNameSnapshot, 'Quick Add Calories');
      expect(entry.note, isNull);
      expect(entry.isQuickCalories, isTrue);
      expect(entry.nutrientsSnapshot.caloriesKcal, 250);
    });

    test('a quick entry with a note shows the note as its name', () async {
      final NutritionLogEntry entry = await repository.addQuickCalories(
        caloriesKcal: 250,
        mealId: 'snacks',
        date: day,
        note: '  عصير  ',
      );

      expect(entry.foodNameSnapshot, 'عصير');
      expect(entry.note, 'عصير');
    });

    test('a photo entry has unknown calories, not zero', () async {
      final NutritionLogEntry entry = await repository.addPhotoEntry(
        mealId: 'lunch',
        date: day,
        photoPath: '/tmp/meal.jpg',
      );

      expect(entry.nutrientsSnapshot.caloriesKcal, isNull);
      expect(entry.photoPath, '/tmp/meal.jpg');
      expect(entry.servingGrams, 0);
      expect(entry.quantity, 1);
    });

    test('a deleted entry disappears, waits for undo, then comes back', () async {
      final NutritionLogEntry entry = await repository.addQuickCalories(
        caloriesKcal: 250,
        mealId: 'snacks',
        date: day,
      );

      await repository.deleteEntry(entry.id);

      expect(await repository.getEntriesForDate(day), isEmpty);
      final List<NutritionLogEntry> deleted = await repository
          .getRecentlyDeletedEntries();
      expect(deleted.single.id, entry.id);
      expect(deleted.single.isDeleted, isTrue);

      await repository.restoreEntry(entry.id);

      expect((await repository.getEntriesForDate(day)).single.id, entry.id);
      expect(await repository.getRecentlyDeletedEntries(), isEmpty);
    });

    test('deleting or restoring an unknown entry does nothing', () async {
      await repository.deleteEntry('missing');
      await repository.restoreEntry('missing');

      expect(await repository.getEntriesForDate(day), isEmpty);
    });

    test('a delete older than the undo window is dropped from storage', () async {
      final String key = 'healthylife_nutrition_flow_entries';
      final Map<String, dynamic> stale = NutritionLogEntry(
        id: 'old_delete',
        foodId: 'food_1',
        foodNameSnapshot: 'Chicken',
        mealId: 'lunch',
        date: day,
        loggedAt: day,
        servingLabelSnapshot: '100 g',
        servingGrams: 100,
        quantity: 1,
        nutrientsSnapshot: _per100g,
        deletedAt: DateTime.now().subtract(const Duration(minutes: 5)),
      ).toJson();
      final Map<String, dynamic> kept = NutritionLogEntry(
        id: 'fresh',
        foodId: 'food_1',
        foodNameSnapshot: 'Chicken',
        mealId: 'lunch',
        date: day,
        loggedAt: day,
        servingLabelSnapshot: '100 g',
        servingGrams: 100,
        quantity: 1,
        nutrientsSnapshot: _per100g,
      ).toJson();
      SharedPreferences.setMockInitialValues(<String, Object>{
        key: jsonEncode(<Map<String, dynamic>>[stale, kept]),
      });
      PrefsCache.clear();

      final List<NutritionLogEntry> entries = await repository
          .getEntriesForDate(day);

      expect(entries.map((NutritionLogEntry e) => e.id), <String>['fresh']);
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(key), isNot(contains('old_delete')));
    });

    test('an entry older than the retention window is not stored', () async {
      final DateTime tooOld = DateTime.now().subtract(
        const Duration(days: 800),
      );

      await repository.addQuickCalories(
        caloriesKcal: 250,
        mealId: 'snacks',
        date: tooOld,
      );

      expect(await repository.getEntriesForDate(tooOld), isEmpty);
    });

    test('entries between two days are start-inclusive and end-exclusive', () async {
      await repository.addQuickCalories(
        caloriesKcal: 100,
        mealId: 'snacks',
        date: day,
      );
      await repository.addQuickCalories(
        caloriesKcal: 200,
        mealId: 'snacks',
        date: nextDay,
      );
      await repository.addQuickCalories(
        caloriesKcal: 300,
        mealId: 'snacks',
        date: DateTime(2026, 12, 8),
      );

      final List<NutritionLogEntry> range = await repository.getEntriesBetween(
        day,
        DateTime(2026, 12, 8),
      );

      expect(
        range.map((NutritionLogEntry e) => e.nutrientsSnapshot.caloriesKcal),
        <double>[100, 200],
      );
    });

    test('updating an entry keeps its original log time', () async {
      final NutritionLogEntry entry = await repository.addQuickCalories(
        caloriesKcal: 250,
        mealId: 'snacks',
        date: day,
      );

      await repository.updateEntry(
        entry.copyWith(
          nutrientsSnapshot: const NutritionValues(caloriesKcal: 400),
          quantity: 3,
          loggedAt: DateTime(2000),
          date: DateTime(2026, 12, 6, 22),
        ),
      );

      final NutritionLogEntry updated = (await repository.getEntriesForDate(
        day,
      )).single;
      expect(updated.id, entry.id);
      expect(updated.loggedAt, entry.loggedAt);
      expect(updated.quantity, 3);
      expect(updated.nutrientsSnapshot.caloriesKcal, 400);
    });

    test('updating an entry that is not there throws', () async {
      final NutritionLogEntry ghost = NutritionLogEntry(
        id: 'ghost',
        foodNameSnapshot: 'Ghost',
        mealId: 'snacks',
        date: day,
        loggedAt: day,
        servingLabelSnapshot: '1 entry',
        servingGrams: 0,
        quantity: 1,
        nutrientsSnapshot: const NutritionValues(),
      );

      await expectLater(
        repository.updateEntry(ghost),
        throwsStateError,
      );
    });
  });

  group('foods', () {
    test('search matches the name and the Arabic name', () async {
      await repository.setFavorite(
        _food(id: 'food_1', name: 'Chicken Breast'),
        true,
      );
      await repository.setFavorite(
        _food(id: 'food_2', name: 'Rice', localizedName: 'أرز'),
        true,
      );

      expect(
        (await repository.searchFoods('chick')).map((FoodItem f) => f.id),
        <String>['food_1'],
      );
      expect(
        (await repository.searchFoods('أرز')).map((FoodItem f) => f.id),
        <String>['food_2'],
      );
      expect((await repository.searchFoods('')).length, 2);
      expect(await repository.searchFoods('nothing here'), isEmpty);
    });

    test('search puts the most recently updated food first', () async {
      await repository.setFavorite(
        _food(id: 'old', updatedAt: DateTime(2026, 1, 1)),
        true,
      );
      await repository.setFavorite(
        _food(id: 'new', updatedAt: DateTime(2026, 12, 1)),
        true,
      );
      await repository.setFavorite(_food(id: 'never'), true);

      expect(
        (await repository.searchFoods('')).map((FoodItem f) => f.id),
        <String>['new', 'old', 'never'],
      );
    });

    test('a food that is not stored is not found', () async {
      expect(await repository.getFoodById('missing'), isNull);

      await repository.setFavorite(_food(), true);
      expect((await repository.getFoodById('food_1'))!.name, 'Chicken Breast');
    });

    test('a favorite can be added and removed again', () async {
      final FoodItem food = _food();

      await repository.setFavorite(food, true);
      expect(
        (await repository.getFavoriteFoods()).map((FoodItem f) => f.id),
        <String>['food_1'],
      );

      await repository.setFavorite(food, false);
      expect(await repository.getFavoriteFoods(), isEmpty);
    });

    test('only custom foods are listed as custom', () async {
      await repository.setFavorite(_food(id: 'mine', isCustom: true), true);
      await repository.setFavorite(_food(id: 'api', isCustom: false), true);

      expect(
        (await repository.getCustomFoods()).map((FoodItem f) => f.id),
        <String>['mine'],
      );
    });

    test('deleting a custom food also drops it from favorites', () async {
      await repository.setFavorite(_food(), true);

      await repository.deleteCustomFood('food_1');

      expect(await repository.getFoodById('food_1'), isNull);
      expect(await repository.getFavoriteFoods(), isEmpty);
    });

    test('deleting a food that came from the API is refused', () async {
      await repository.setFavorite(_food(id: 'api', isCustom: false), true);

      await repository.deleteCustomFood('api');

      expect(await repository.getFoodById('api'), isNotNull);
    });

    test('recent foods follow the newest logged entries', () async {
      final FoodItem first = _food(id: 'food_1', name: 'Chicken');
      final FoodItem second = _food(id: 'food_2', name: 'Rice');

      await repository.addFoodEntry(
        food: first,
        serving: _serving,
        quantity: 1,
        mealId: 'lunch',
        date: day,
      );
      await repository.addFoodEntry(
        food: second,
        serving: _serving,
        quantity: 1,
        mealId: 'lunch',
        date: day,
      );

      final List<FoodItem> recent = await repository.getRecentFoods();
      expect(recent.map((FoodItem f) => f.id), <String>['food_2', 'food_1']);
      expect((await repository.getRecentFoods(limit: 1)).single.id, 'food_2');
    });

    test('a quick entry does not appear in recent foods', () async {
      await repository.addQuickCalories(
        caloriesKcal: 250,
        mealId: 'snacks',
        date: day,
      );

      expect(await repository.getRecentFoods(), isEmpty);
    });
  });

  group('saved meals', () {
    test('saving a meal with nothing in it is refused', () async {
      await expectLater(
        repository.saveMealTemplate(
          name: 'Empty',
          sourceDate: day,
          sourceMealId: 'lunch',
        ),
        throwsStateError,
      );
    });

    test('a saved meal keeps a quick entry as one 100 g serving', () async {
      await repository.addQuickCalories(
        caloriesKcal: 250,
        mealId: 'lunch',
        date: day,
      );

      final SavedNutritionMeal meal = await repository.saveMealTemplate(
        name: 'Quick lunch',
        sourceDate: day,
        sourceMealId: 'lunch',
      );

      expect(meal.items.single.servingGrams, 100);
      expect(meal.items.single.nutrients.caloriesKcal, 250);
      expect(meal.isRecipe, isFalse);
      expect((await repository.getSavedMeals()).single.name, 'Quick lunch');
    });

    test('a meal needs a name and at least one item', () async {
      await expectLater(
        repository.createSavedMeal(
          name: '   ',
          items: const <SavedNutritionMealItem>[
            SavedNutritionMealItem(
              foodName: 'Rice',
              servingLabel: '100 g',
              servingGrams: 100,
              quantity: 1,
              nutrients: _per100g,
            ),
          ],
        ),
        throwsArgumentError,
      );

      await expectLater(
        repository.createSavedMeal(
          name: 'Empty',
          items: const <SavedNutritionMealItem>[],
        ),
        throwsArgumentError,
      );
    });

    test('logging a saved meal adds every item to the chosen meal', () async {
      final SavedNutritionMeal meal = await repository.createSavedMeal(
        name: 'Breakfast',
        items: const <SavedNutritionMealItem>[
          SavedNutritionMealItem(
            foodId: 'food_1',
            foodName: 'Oats',
            servingLabel: 'cup',
            servingGrams: 90,
            quantity: 1,
            nutrients: _per100g,
          ),
          SavedNutritionMealItem(
            foodName: 'Milk',
            servingLabel: 'glass',
            servingGrams: 0,
            quantity: 2,
            nutrients: _per100g,
          ),
        ],
        isRecipe: true,
      );

      await repository.logSavedMeal(
        savedMealId: meal.id,
        date: nextDay,
        mealId: 'breakfast',
      );

      final List<NutritionLogEntry> entries = await repository
          .getEntriesForDate(nextDay);
      expect(entries.length, 2);
      expect(
        entries.map((NutritionLogEntry e) => e.mealId).toSet(),
        <String>{'breakfast'},
      );
      // An item with no weight is logged as a 100 g serving.
      expect(
        entries.map((NutritionLogEntry e) => e.servingGrams).toSet(),
        <double>{90, 100},
      );
    });

    test('logging a saved meal that is gone throws', () async {
      await expectLater(
        repository.logSavedMeal(
          savedMealId: 'missing',
          date: day,
          mealId: 'lunch',
        ),
        throwsStateError,
      );
    });

    test('a saved meal can be deleted', () async {
      final SavedNutritionMeal meal = await repository.createSavedMeal(
        name: 'Snack',
        items: const <SavedNutritionMealItem>[
          SavedNutritionMealItem(
            foodName: 'Apple',
            servingLabel: 'medium',
            servingGrams: 180,
            quantity: 1,
            nutrients: _per100g,
          ),
        ],
      );

      await repository.deleteSavedMeal(meal.id);

      expect(await repository.getSavedMeals(), isEmpty);
    });
  });

  group('copying', () {
    test('a meal copies to another day and meal', () async {
      await repository.addFoodEntry(
        food: _food(),
        serving: _serving,
        quantity: 1,
        mealId: 'lunch',
        date: day,
      );
      await repository.addFoodEntry(
        food: _food(id: 'food_2', name: 'Rice'),
        serving: _serving,
        quantity: 1,
        mealId: 'lunch',
        date: day,
      );
      await repository.addQuickCalories(
        caloriesKcal: 100,
        mealId: 'breakfast',
        date: day,
      );

      final int copied = await repository.copyMeal(
        sourceDate: day,
        sourceMealId: 'lunch',
        destinationDate: nextDay,
        destinationMealId: 'dinner',
      );

      expect(copied, 2);
      final List<NutritionLogEntry> destination = await repository
          .getEntriesForDate(nextDay);
      expect(destination.length, 2);
      expect(
        destination.map((NutritionLogEntry e) => e.mealId).toSet(),
        <String>{'dinner'},
      );
      // The source day is untouched.
      expect((await repository.getEntriesForDate(day)).length, 3);
    });

    test('copying a meal keeps its own meal when no destination is given', () async {
      await repository.addQuickCalories(
        caloriesKcal: 100,
        mealId: 'breakfast',
        date: day,
      );

      await repository.copyMeal(
        sourceDate: day,
        sourceMealId: 'breakfast',
        destinationDate: nextDay,
      );

      expect(
        (await repository.getEntriesForDate(nextDay)).single.mealId,
        'breakfast',
      );
    });

    test('copying a day takes every meal', () async {
      await repository.addQuickCalories(
        caloriesKcal: 100,
        mealId: 'breakfast',
        date: day,
      );
      await repository.addQuickCalories(
        caloriesKcal: 200,
        mealId: 'lunch',
        date: day,
      );

      final int copied = await repository.copyDay(
        sourceDate: day,
        destinationDate: nextDay,
      );

      expect(copied, 2);
      expect((await repository.getEntriesForDate(nextDay)).length, 2);
    });

    test('copying a day can take only the chosen meals', () async {
      await repository.addQuickCalories(
        caloriesKcal: 100,
        mealId: 'breakfast',
        date: day,
      );
      await repository.addQuickCalories(
        caloriesKcal: 200,
        mealId: 'lunch',
        date: day,
      );

      final int copied = await repository.copyDay(
        sourceDate: day,
        destinationDate: nextDay,
        mealIds: <String>{'lunch'},
      );

      expect(copied, 1);
      expect(
        (await repository.getEntriesForDate(nextDay)).single.mealId,
        'lunch',
      );
    });

    test('copying an empty day copies nothing', () async {
      expect(
        await repository.copyDay(sourceDate: day, destinationDate: nextDay),
        0,
      );
    });
  });

  group('targets', () {
    test('the newest target that has started is the one used', () async {
      await repository.saveTargets(
        NutritionTargets(
          effectiveFrom: DateTime(2026, 11, 1),
          caloriesKcal: 2200,
        ),
      );
      await repository.saveTargets(
        NutritionTargets(
          effectiveFrom: DateTime(2026, 12, 1),
          caloriesKcal: 1900,
        ),
      );

      expect(
        (await repository.getTargetsForDate(DateTime(2026, 12, 6)))
            .caloriesKcal,
        1900,
      );
      expect(
        (await repository.getTargetsForDate(DateTime(2026, 11, 15)))
            .caloriesKcal,
        2200,
      );
    });

    test('a target saved twice for the same day replaces the first', () async {
      await repository.saveTargets(
        NutritionTargets(
          effectiveFrom: DateTime(2026, 12, 1, 9),
          caloriesKcal: 2200,
        ),
      );
      await repository.saveTargets(
        NutritionTargets(
          effectiveFrom: DateTime(2026, 12, 1, 20),
          caloriesKcal: 1800,
        ),
      );

      expect(
        (await repository.getTargetsForDate(day)).caloriesKcal,
        1800,
      );
    });

    test('with no saved target the profile decides the goal', () async {
      final NutritionTargets targets = await repository.getTargetsForDate(day);

      // The onboarding profile is empty in this test, so there is nothing to
      // derive a calorie goal from and the screen keeps its own default.
      expect(targets.effectiveFrom, DateTime(2000));
      expect(targets.caloriesKcal, isNull);
      expect(targets.proteinG, isNull);
    });
  });

  group('selection and export', () {
    test('the last used serving is remembered, with the clamped quantity', () async {
      expect(await repository.getLastUsedSelection('food_1'), isNull);

      await repository.addFoodEntry(
        food: _food(),
        serving: _serving,
        quantity: 0,
        mealId: 'lunch',
        date: day,
      );

      final NutritionFoodSelection? selection = await repository
          .getLastUsedSelection('food_1');
      expect(selection!.servingId, 's100');
      expect(selection.quantity, 0.01);
      expect(await repository.getLastUsedSelection('other_food'), isNull);
    });

    test('the export carries every list and the scope', () async {
      await repository.addQuickCalories(
        caloriesKcal: 250,
        mealId: 'snacks',
        date: day,
      );
      await repository.setFavorite(_food(), true);
      await repository.saveTargets(
        NutritionTargets(effectiveFrom: day, caloriesKcal: 2000),
      );

      final Map<String, dynamic> export =
          jsonDecode(await repository.exportNutritionData())
              as Map<String, dynamic>;

      expect(export['scope'], 'healthylife_nutrition_flow_');
      expect((export['entries'] as List<dynamic>).length, 1);
      expect((export['foods'] as List<dynamic>).length, 1);
      expect((export['targets'] as List<dynamic>).length, 1);
      expect((export['favorites'] as List<dynamic>), <String>['food_1']);
      expect((export['savedMeals'] as List<dynamic>), isEmpty);
      expect(export['exportedAt'], isA<String>());
    });

    test('deleting all data leaves another account alone', () async {
      await repository.addQuickCalories(
        caloriesKcal: 250,
        mealId: 'snacks',
        date: day,
      );
      final LocalNutritionRepository other = LocalNutritionRepository(
        storageScope: 'other',
      );
      await other.addQuickCalories(
        caloriesKcal: 300,
        mealId: 'snacks',
        date: day,
      );

      await repository.deleteAllNutritionData();

      expect(await repository.getEntriesForDate(day), isEmpty);
      expect((await other.getEntriesForDate(day)).single.nutrientsSnapshot
          .caloriesKcal, 300);
    });
  });
}
