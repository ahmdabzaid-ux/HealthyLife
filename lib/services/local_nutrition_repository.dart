import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/nutrition_models.dart';
import 'account_scope.dart';
import 'nutrition_repository.dart';
import 'profile_data_store.dart';
import 'profile_targets.dart';
import 'serial_queue.dart';
import 'storage/prefs_cache.dart';
import 'storage/safe_json_store.dart';
import 'storage/retention.dart';
import 'app_feedback.dart';

/// Local prototype repository. It contains NO preloaded or fake foods.
/// Foods appear in search only if returned/cached by a future API integration
/// or created by the user as a Custom Food.
///
/// Pass the authenticated user's stable ID as [storageScope] when that ID is
/// available. The default scope is for the current local prototype only.
class LocalNutritionRepository implements NutritionRepository {
  LocalNutritionRepository({String? storageScope})
    : _explicitScope = storageScope == null ? null : _safeScope(storageScope);

  /// A scope pinned at construction, or null to follow the signed-in account.
  final String? _explicitScope;

  /// Resolved on every call, so a repository built before the account was known
  /// can never keep writing into the previous account's namespace.
  String get _prefix =>
      'healthylife_nutrition_${_explicitScope ?? _safeScope(AccountScope.id)}_';
  static const Duration _undoWindow = Duration(seconds: 30);

  /// Serializes writes so two quick actions cannot overwrite each other's entry.
  /// Reads that prune expired deletes also run here, because pruning writes.
  /// Shared, because every screen builds its own repository instance.
  final SerialQueue _queue = SerialQueue.shared('nutrition');

  static String _safeScope(String scope) =>
      scope.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
  String _key(String suffix) => '$_prefix$suffix';
  String _newId(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}';

  /// The decoded list, parsed once per key. The nutrition screen reads the
  /// food list once per logged entry, so this is what keeps that from becoming
  /// a full JSON parse per row.
  SafeJsonStore? _safe;
  Future<SafeJsonStore> get _safeStore async => _safe ??= SafeJsonStore(
    backend: SharedPrefsBackend(await SharedPreferences.getInstance()),
  );

  Future<List<Map<String, dynamic>>> _readMapList(String key) async {
    final cached = PrefsCache.get<List<Map<String, dynamic>>>(key);
    if (cached != null) return _copy(cached);

    final safe = await _safeStore;
    final decoded = await safe.readList(key, area: 'التغذية');
    if (decoded == null) {
      PrefsCache.put(key, <Map<String, dynamic>>[]);
      return <Map<String, dynamic>>[];
    }
    final values = <Map<String, dynamic>>[];
    for (final item in decoded) {
      if (item is! Map) continue;
      try {
        values.add(Map<String, dynamic>.from(item));
      } catch (error) {
        AppLog.warn('lib/services/local_nutrition_repository.dart', error);
        // Skip one unreadable row instead of dropping the whole list.
      }
    }
    PrefsCache.put(key, values);
    return _copy(values);
  }

  /// A shallow copy, so a caller that mutates the list cannot change what is
  /// cached before the write that stores it.
  List<Map<String, dynamic>> _copy(List<Map<String, dynamic>> values) =>
      values.map((item) => Map<String, dynamic>.of(item)).toList();

  Future<void> _writeMapList(
    String key,
    List<Map<String, dynamic>> values,
  ) async {
    final safe = await _safeStore;
    await safe.write(key, jsonEncode(values), area: 'التغذية');
    PrefsCache.put(key, _copy(values));
  }

  Future<List<FoodItem>> _readFoods() async =>
      (await _readMapList(_key('foods'))).map(FoodItem.fromJson).toList();

  Future<void> _writeFoods(List<FoodItem> foods) =>
      _writeMapList(_key('foods'), foods.map((food) => food.toJson()).toList());

  Future<void> _cacheFood(FoodItem food) async {
    final foods = await _readFoods();
    final index = foods.indexWhere((item) => item.id == food.id);
    if (index >= 0) {
      foods[index] = food;
    } else {
      foods.add(food);
    }
    await _writeFoods(foods);
  }

  Future<List<NutritionLogEntry>> _readEntries({
    bool pruneExpiredDeletes = true,
  }) async {
    final raw = await _readMapList(_key('entries'));
    var entries = raw.map(NutritionLogEntry.fromJson).toList();
    if (pruneExpiredDeletes) {
      final now = DateTime.now();
      final keep = entries
          .where(
            (entry) =>
                !entry.isDeleted ||
                now.difference(entry.deletedAt!) <= _undoWindow,
          )
          .toList();
      if (keep.length != entries.length) {
        entries = keep;
        await _writeEntries(entries);
      }
    }
    return entries;
  }

  Future<void> _writeEntries(List<NutritionLogEntry> entries) => _writeMapList(
    _key('entries'),
    entries
        .where((entry) => Retention.keepsDailyLog(entry.date))
        .map((entry) => entry.toJson())
        .toList(),
  );

  Future<List<NutritionTargets>> _readTargets() async =>
      (await _readMapList(_key('targets')))
          .map(NutritionTargets.fromJson)
          .toList();

  Future<void> _writeTargets(List<NutritionTargets> targets) => _writeMapList(
    _key('targets'),
    targets.map((target) => target.toJson()).toList(),
  );

  Future<List<SavedNutritionMeal>> _readSavedMeals() async =>
      (await _readMapList(_key('saved_meals')))
          .map(SavedNutritionMeal.fromJson)
          .toList();

  Future<void> _writeSavedMeals(List<SavedNutritionMeal> meals) =>
      _writeMapList(
        _key('saved_meals'),
        meals.map((meal) => meal.toJson()).toList(),
      );

  Future<List<String>> _readStringList(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(key) ?? <String>[];
  }

  Future<void> _writeStringList(String key, List<String> values) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(key, values);
  }

  @override
  Future<List<FoodItem>> searchFoods(String query) async {
    final foods = await _readFoods();
    final q = query.trim().toLowerCase();
    final sorted =
        foods.where((food) {
          if (q.isEmpty) return true;
          return food.name.toLowerCase().contains(q) ||
              (food.localizedName?.toLowerCase().contains(q) ?? false);
        }).toList()..sort(
          (a, b) => (b.updatedAt ?? DateTime(2000)).compareTo(
            a.updatedAt ?? DateTime(2000),
          ),
        );
    return sorted;
  }

  @override
  Future<FoodItem?> getFoodById(String foodId) async {
    for (final food in await _readFoods()) {
      if (food.id == foodId) return food;
    }
    return null;
  }

  @override
  Future<List<FoodItem>> getRecentFoods({int limit = 20}) =>
      _queue.run(() async {
        final entries = (await _readEntries())
          ..removeWhere((item) => item.isDeleted || item.foodId == null);
        entries.sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
        final foods = await _readFoods();
        final result = <FoodItem>[];
        final seen = <String>{};
        for (final entry in entries) {
          final id = entry.foodId!;
          if (!seen.add(id)) continue;
          final index = foods.indexWhere((food) => food.id == id);
          if (index >= 0) result.add(foods[index]);
          if (result.length >= limit) break;
        }
        return result;
      });

  @override
  Future<List<FoodItem>> getFavoriteFoods() async {
    final favorites = (await _readStringList(_key('favorites'))).toSet();
    return (await _readFoods())
        .where((food) => favorites.contains(food.id))
        .toList();
  }

  @override
  Future<List<FoodItem>> getCustomFoods() async =>
      (await _readFoods()).where((food) => food.isCustom).toList();

  @override
  Future<void> setFavorite(FoodItem food, bool favorite) =>
      _queue.run(() async {
        await _cacheFood(food);
        final favorites = await _readStringList(_key('favorites'));
        if (favorite && !favorites.contains(food.id)) favorites.add(food.id);
        if (!favorite) favorites.removeWhere((id) => id == food.id);
        await _writeStringList(_key('favorites'), favorites);
      });

  @override
  Future<List<NutritionLogEntry>> getEntriesForDate(DateTime date) =>
      _queue.run(() => _entriesForDate(date));

  Future<List<NutritionLogEntry>> _entriesForDate(DateTime date) async {
    final key = nutritionDateKey(date);
    final entries = await _readEntries();
    final result =
        entries
            .where(
              (entry) =>
                  !entry.isDeleted && nutritionDateKey(entry.date) == key,
            )
            .toList()
          ..sort((a, b) => a.loggedAt.compareTo(b.loggedAt));
    return result;
  }

  @override
  Future<List<NutritionLogEntry>> getEntriesBetween(
    DateTime startInclusive,
    DateTime endExclusive,
  ) => _queue.run(() async {
    final start = nutritionDateOnly(startInclusive);
    final end = nutritionDateOnly(endExclusive);
    final entries = await _readEntries();
    return entries.where((entry) {
      final date = nutritionDateOnly(entry.date);
      return !entry.isDeleted && !date.isBefore(start) && date.isBefore(end);
    }).toList()..sort((a, b) => a.loggedAt.compareTo(b.loggedAt));
  });

  @override
  Future<List<NutritionLogEntry>> getRecentlyDeletedEntries() =>
      _queue.run(() async {
        final entries = await _readEntries();
        final cutoff = DateTime.now().subtract(_undoWindow);
        return entries
            .where(
              (entry) =>
                  entry.deletedAt != null && entry.deletedAt!.isAfter(cutoff),
            )
            .toList()
          ..sort((a, b) => b.deletedAt!.compareTo(a.deletedAt!));
      });

  @override
  Future<NutritionLogEntry> addFoodEntry({
    required FoodItem food,
    required FoodServingOption serving,
    required double quantity,
    required String mealId,
    required DateTime date,
  }) => _queue.run(() async {
    final safeQuantity = NutritionValues.clampQuantity(quantity);
    final entry = NutritionLogEntry(
      id: _newId('entry'),
      foodId: food.id,
      foodNameSnapshot: food.name,
      mealId: mealId,
      date: nutritionDateOnly(date),
      loggedAt: DateTime.now(),
      servingLabelSnapshot: serving.label,
      servingGrams: serving.grams,
      quantity: safeQuantity,
      nutrientsSnapshot: NutritionValues.fromPer100g(
        food.nutrientsPer100g,
        serving.grams,
        safeQuantity,
      ),
    );
    final entries = await _readEntries();
    entries.add(entry);
    await _writeEntries(entries);
    await _cacheFood(food);
    await _saveLastUsedSelection(
      foodId: food.id,
      servingId: serving.id,
      quantity: safeQuantity,
    );
    return entry;
  });

  @override
  Future<NutritionLogEntry> addQuickCalories({
    required double caloriesKcal,
    required String mealId,
    required DateTime date,
    String? note,
    String? photoPath,
  }) => _queue.run(() async {
    if (caloriesKcal <= 0) {
      throw ArgumentError('Calories must be greater than zero.');
    }
    final entry = NutritionLogEntry(
      id: _newId('quick_calories'),
      foodNameSnapshot: note?.trim().isNotEmpty == true
          ? note!.trim()
          : 'Quick Add Calories',
      mealId: mealId,
      date: nutritionDateOnly(date),
      loggedAt: DateTime.now(),
      servingLabelSnapshot: '1 entry',
      servingGrams: 0,
      quantity: 1,
      nutrientsSnapshot: NutritionValues(caloriesKcal: caloriesKcal),
      isQuickCalories: true,
      note: note?.trim().isEmpty == true ? null : note?.trim(),
      photoPath: photoPath,
    );
    final entries = await _readEntries();
    entries.add(entry);
    await _writeEntries(entries);
    return entry;
  });

  @override
  Future<NutritionLogEntry> addPhotoEntry({
    required String mealId,
    required DateTime date,
    required String photoPath,
  }) => _queue.run(() async {
    final entry = NutritionLogEntry(
      id: _newId('photo_meal'),
      foodNameSnapshot: 'Photo meal',
      mealId: mealId,
      date: nutritionDateOnly(date),
      loggedAt: DateTime.now(),
      servingLabelSnapshot: '1 entry',
      servingGrams: 0,
      quantity: 1,
      // No calories yet: they are unknown, not zero.
      nutrientsSnapshot: const NutritionValues(),
      photoPath: photoPath,
    );
    final entries = await _readEntries();
    entries.add(entry);
    await _writeEntries(entries);
    return entry;
  });

  @override
  Future<void> updateEntry(NutritionLogEntry entry) => _queue.run(() async {
    final entries = await _readEntries();
    final index = entries.indexWhere((item) => item.id == entry.id);
    if (index < 0) throw StateError('Nutrition entry not found.');
    entries[index] = entry.copyWith(
      date: nutritionDateOnly(entry.date),
      loggedAt: entries[index].loggedAt,
      clearDeletedAt: true,
    );
    await _writeEntries(entries);
  });

  @override
  Future<void> deleteEntry(String entryId) => _queue.run(() async {
    final entries = await _readEntries();
    final index = entries.indexWhere(
      (item) => item.id == entryId && !item.isDeleted,
    );
    if (index < 0) return;
    entries[index] = entries[index].copyWith(deletedAt: DateTime.now());
    await _writeEntries(entries);
  });

  @override
  Future<void> restoreEntry(String entryId) => _queue.run(() async {
    final entries = await _readEntries();
    final index = entries.indexWhere(
      (item) => item.id == entryId && item.isDeleted,
    );
    if (index < 0) return;
    entries[index] = entries[index].copyWith(clearDeletedAt: true);
    await _writeEntries(entries);
  });

  @override
  Future<NutritionTargets> getTargetsForDate(DateTime date) async {
    final targets = await _readTargets();
    targets.sort((a, b) => a.effectiveFrom.compareTo(b.effectiveFrom));
    NutritionTargets? selected;
    for (final target in targets) {
      if (!nutritionDateOnly(target.effectiveFrom)
          .isAfter(nutritionDateOnly(date))) {
        selected = target;
      }
    }
    if (selected != null) return selected;
    // No target was set on the goals screen: derive the calorie goal from the
    // onboarding profile (Mifflin-St Jeor x activity level, moved by the
    // onboarding goal) and split it into macros.
    final calories = ProfileTargets.dailyCalories(
      await ProfileDataStore.load(),
    );
    final macros = ProfileTargets.macrosFor(calories);
    return NutritionTargets(
      effectiveFrom: DateTime(2000),
      caloriesKcal: calories,
      proteinG: macros?.proteinG.toDouble(),
      carbsG: macros?.carbsG.toDouble(),
      fatG: macros?.fatG.toDouble(),
    );
  }

  @override
  Future<void> saveTargets(NutritionTargets targets) => _queue.run(() async {
    final all = await _readTargets();
    final effectiveKey = nutritionDateKey(targets.effectiveFrom);
    all.removeWhere(
      (item) => nutritionDateKey(item.effectiveFrom) == effectiveKey,
    );
    all.add(targets);
    all.sort((a, b) => a.effectiveFrom.compareTo(b.effectiveFrom));
    await _writeTargets(all);
  });

  /// Creates or updates a custom food.
  ///
  /// Editing a food must not change how it is served. The edit form always
  /// normalises to 100 g, so when it sends back a single 100 g serving for a
  /// food that already has a different one, the stored serving wins and only
  /// the nutrient values are replaced.
  @override
  Future<FoodItem> saveCustomFood(FoodItem food) => _queue.run(() async {
    final id = food.id.isEmpty ? _newId('custom_food') : food.id;
    final existing = id == food.id ? await getFoodById(id) : null;
    final servings = _servingsForUpdate(existing, food.servings);
    final custom = FoodItem(
      id: id,
      name: food.name.trim(),
      localizedName: food.localizedName?.trim(),
      imageUrl: food.imageUrl?.trim().isEmpty == true
          ? null
          : food.imageUrl?.trim(),
      source: 'user_custom',
      isCustom: true,
      servings: servings,
      nutrientsPer100g: food.nutrientsPer100g,
      updatedAt: DateTime.now(),
    );
    await _cacheFood(custom);
    return custom;
  });

  static List<FoodServingOption> _servingsForUpdate(
    FoodItem? existing,
    List<FoodServingOption> incoming,
  ) {
    final stored = existing?.servings ?? const <FoodServingOption>[];
    final looksLikeFormDefault =
        incoming.length == 1 && incoming.first.grams == 100;
    if (looksLikeFormDefault &&
        stored.isNotEmpty &&
        stored.first.grams != 100) {
      return stored;
    }
    return incoming;
  }

  @override
  Future<void> deleteCustomFood(String foodId) => _queue.run(() async {
    final foods = await _readFoods();
    final target = foods.where((food) => food.id == foodId).toList();
    if (target.isEmpty || !target.first.isCustom) return;
    foods.removeWhere((food) => food.id == foodId);
    await _writeFoods(foods);
    final favorites = await _readStringList(_key('favorites'))
      ..remove(foodId);
    await _writeStringList(_key('favorites'), favorites);
  });

  @override
  Future<NutritionFoodSelection?> getLastUsedSelection(String foodId) async {
    final safe = await _safeStore;
    final decoded = await safe.readMap(
      '${_key('last_selection')}_$foodId',
      area: 'التغذية',
    );
    if (decoded == null) return null;
    try {
      return NutritionFoodSelection.fromJson(
        Map<String, dynamic>.from(decoded),
      );
    } catch (error) {
      AppLog.warn('lib/services/local_nutrition_repository.dart', error);
      return null;
    }
  }

  @override
  Future<void> saveLastUsedSelection({
    required String foodId,
    required String servingId,
    required double quantity,
  }) => _queue.run(
    () => _saveLastUsedSelection(
      foodId: foodId,
      servingId: servingId,
      quantity: quantity,
    ),
  );

  Future<void> _saveLastUsedSelection({
    required String foodId,
    required String servingId,
    required double quantity,
  }) async {
    final safe = await _safeStore;
    await safe.write(
      '${_key('last_selection')}_$foodId',
      jsonEncode(
        NutritionFoodSelection(
          servingId: servingId,
          quantity: quantity,
        ).toJson(),
      ),
      area: 'التغذية',
    );
  }

  @override
  Future<List<SavedNutritionMeal>> getSavedMeals() async => _readSavedMeals();

  @override
  Future<SavedNutritionMeal> saveMealTemplate({
    required String name,
    required DateTime sourceDate,
    required String sourceMealId,
    bool isRecipe = false,
  }) => _queue.run(() async {
    final entries = await _entriesForDate(sourceDate);
    final items = entries
        .where((entry) => entry.mealId == sourceMealId)
        .map(
          (entry) => SavedNutritionMealItem(
            foodId: entry.foodId,
            foodName: entry.foodNameSnapshot,
            servingLabel: entry.servingLabelSnapshot,
            // A quick-calories entry has no serving weight. Storing 0 g here
            // made the re-logged copy impossible to edit (every per-100 g value
            // divided by zero and came back empty), so a quick entry keeps its
            // calories as one 100 g serving instead.
            servingGrams: entry.servingGrams > 0 ? entry.servingGrams : 100,
            quantity: entry.quantity,
            nutrients: entry.nutrientsSnapshot,
          ),
        )
        .toList();
    if (items.isEmpty) throw StateError('There are no entries to save.');
    return _createSavedMeal(name: name, items: items, isRecipe: isRecipe);
  });

  @override
  Future<SavedNutritionMeal> createSavedMeal({
    required String name,
    required List<SavedNutritionMealItem> items,
    bool isRecipe = false,
  }) => _queue.run(
    () => _createSavedMeal(name: name, items: items, isRecipe: isRecipe),
  );

  Future<SavedNutritionMeal> _createSavedMeal({
    required String name,
    required List<SavedNutritionMealItem> items,
    bool isRecipe = false,
  }) async {
    if (name.trim().isEmpty || items.isEmpty) {
      throw ArgumentError('A name and at least one item are required.');
    }
    final meal = SavedNutritionMeal(
      id: _newId(isRecipe ? 'recipe' : 'saved_meal'),
      name: name.trim(),
      items: List<SavedNutritionMealItem>.unmodifiable(items),
      createdAt: DateTime.now(),
      isRecipe: isRecipe,
    );
    final meals = await _readSavedMeals();
    meals.add(meal);
    await _writeSavedMeals(meals);
    return meal;
  }

  @override
  Future<void> deleteSavedMeal(String savedMealId) => _queue.run(() async {
    final meals = await _readSavedMeals();
    meals.removeWhere((meal) => meal.id == savedMealId);
    await _writeSavedMeals(meals);
  });

  @override
  Future<void> logSavedMeal({
    required String savedMealId,
    required DateTime date,
    required String mealId,
  }) => _queue.run(() async {
    final saved = (await _readSavedMeals())
        .where((item) => item.id == savedMealId)
        .toList();
    if (saved.isEmpty) throw StateError('Saved meal not found.');
    final entries = await _readEntries();
    final now = DateTime.now();
    var offset = 0;
    for (final item in saved.first.items) {
      entries.add(
        NutritionLogEntry(
          id: _newId('entry_${offset++}'),
          foodId: item.foodId,
          foodNameSnapshot: item.foodName,
          mealId: mealId,
          date: nutritionDateOnly(date),
          loggedAt: now.add(Duration(microseconds: offset)),
          servingLabelSnapshot: item.servingLabel,
          servingGrams: item.servingGrams > 0 ? item.servingGrams : 100,
          quantity: item.quantity,
          nutrientsSnapshot: item.nutrients,
        ),
      );
    }
    await _writeEntries(entries);
  });

  @override
  Future<int> copyMeal({
    required DateTime sourceDate,
    required String sourceMealId,
    required DateTime destinationDate,
    String? destinationMealId,
  }) => _queue.run(() async {
    final source = (await _entriesForDate(sourceDate))
        .where((entry) => entry.mealId == sourceMealId)
        .toList();
    final entries = await _readEntries();
    final now = DateTime.now();
    var offset = 0;
    for (final entry in source) {
      entries.add(
        NutritionLogEntry(
          id: _newId('entry_copy_${offset++}'),
          foodId: entry.foodId,
          foodNameSnapshot: entry.foodNameSnapshot,
          mealId: destinationMealId ?? entry.mealId,
          date: nutritionDateOnly(destinationDate),
          loggedAt: now.add(Duration(microseconds: offset)),
          servingLabelSnapshot: entry.servingLabelSnapshot,
          servingGrams: entry.servingGrams,
          quantity: entry.quantity,
          nutrientsSnapshot: entry.nutrientsSnapshot,
          isQuickCalories: entry.isQuickCalories,
          note: entry.note,
        ),
      );
    }
    await _writeEntries(entries);
    return source.length;
  });

  @override
  Future<int> copyDay({
    required DateTime sourceDate,
    required DateTime destinationDate,
    Set<String>? mealIds,
  }) => _queue.run(() async {
    final source = await _entriesForDate(sourceDate);
    final selected = mealIds == null
        ? source
        : source.where((entry) => mealIds.contains(entry.mealId)).toList();
    final entries = await _readEntries();
    final now = DateTime.now();
    var offset = 0;
    for (final entry in selected) {
      entries.add(
        NutritionLogEntry(
          id: _newId('entry_copy_${offset++}'),
          foodId: entry.foodId,
          foodNameSnapshot: entry.foodNameSnapshot,
          mealId: entry.mealId,
          date: nutritionDateOnly(destinationDate),
          loggedAt: now.add(Duration(microseconds: offset)),
          servingLabelSnapshot: entry.servingLabelSnapshot,
          servingGrams: entry.servingGrams,
          quantity: entry.quantity,
          nutrientsSnapshot: entry.nutrientsSnapshot,
          isQuickCalories: entry.isQuickCalories,
          note: entry.note,
        ),
      );
    }
    await _writeEntries(entries);
    return selected.length;
  });

  @override
  Future<String> exportNutritionData() => _queue.run(() async {
    final prefs = await SharedPreferences.getInstance();
    final data = <String, dynamic>{
      'exportedAt': DateTime.now().toIso8601String(),

      'foods': await _readMapList(_key('foods')),
      'entries': await _readMapList(_key('entries')),
      'targets': await _readMapList(_key('targets')),
      'favorites': prefs.getStringList(_key('favorites')) ?? <String>[],
      'savedMeals': await _readMapList(_key('saved_meals')),
      'scope': _prefix,
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  });

  @override
  Future<void> deleteAllNutritionData() => _queue.run(() async {
    final prefs = await SharedPreferences.getInstance();
    final prefix = _prefix;
    final allKeys = prefs
        .getKeys()
        .where((key) => key.startsWith(prefix))
        .toList();
    for (final key in allKeys) {
      await prefs.remove(key);
      PrefsCache.invalidate(key);
    }
  });
}
