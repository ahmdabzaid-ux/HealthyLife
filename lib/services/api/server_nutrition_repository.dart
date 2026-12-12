import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../models/nutrition_models.dart';
import '../account_scope.dart';
import '../app_feedback.dart';
import '../local_nutrition_repository.dart';
import 'api_client.dart';
import 'api_exception.dart';
import 'api_routes.dart';
import 'api_sync.dart';

/// Nutrition, with the food search answered by the backend catalogue.
///
/// Everything else stays exactly as it is: entries, targets, favourites, saved
/// meals and the user's own foods all keep coming from the device, because the
/// API has no endpoint for them. Only [searchFoods] changes, and only when the
/// request succeeds:
///
/// - the server's foods come first, sorted by name;
/// - the user's own foods follow, so a custom food never disappears just
///   because the device is online;
/// - a name the server already returned is not listed twice;
/// - when the request fails for any reason (no network, a timeout, a refusal,
///   an answer that is not a list) the local search is returned untouched, so
///   the screen behaves exactly as it does today.
///
/// The endpoint needs no token, so the search works before signing in.
class ServerNutritionRepository extends LocalNutritionRepository {
  ServerNutritionRepository({
    super.storageScope,
    ApiClient? client,
    ApiSync? sync,
  }) : _clientOverride = client,
       _syncOverride = sync;

  /// Prefix for a food that came from the server, so its id can never collide
  /// with a food stored on the device.
  static const String serverIdPrefix = 'api-';

  /// The cache that keeps a food the user picked from the server findable by
  /// id afterwards, when an entry is edited or the recent list is read.
  static String get cacheKey =>
      AccountScope.key('healthylife.nutrition.server_foods.v1');

  /// How many server foods are remembered. Ten are seeded today.
  static const int cacheLimit = 200;

  final ApiClient? _clientOverride;
  final ApiSync? _syncOverride;

  /// Read on each call, so the repository always uses the client in force.
  ApiClient get _client => _clientOverride ?? ApiClient.shared;
  ApiSync get _sync => _syncOverride ?? ApiSync.instance;

  /// Logs the meal on the device and mirrors it to `POST /api/food-log`, which
  /// takes exactly what the app keeps for a food entry: the name, the portion
  /// in grams, the calories, the meal and the date.
  ///
  /// Entries the API cannot describe stay on the device: a quick-calories entry
  /// has no portion in grams, a photo entry has no calories yet, and a portion
  /// outside 1-5000 g or calories outside 0-20000 would be refused.
  @override
  Future<NutritionLogEntry> addFoodEntry({
    required FoodItem food,
    required FoodServingOption serving,
    required double quantity,
    required String mealId,
    required DateTime date,
  }) async {
    final NutritionLogEntry entry = await super.addFoodEntry(
      food: food,
      serving: serving,
      quantity: quantity,
      mealId: mealId,
      date: date,
    );
    final Map<String, Object>? body = logBody(entry);
    if (body == null) return entry;
    await _sync.attempt(
      'nutrition.add',
      (ApiClient client) => client.post(
        ApiRoutes.foodLog,
        body: body,
        authenticated: true,
      ),
    );
    return entry;
  }

  /// The body `LogFoodLogDto` accepts for [entry], or null when the API cannot
  /// describe the entry.
  static Map<String, Object>? logBody(NutritionLogEntry entry) {
    final String name = entry.foodNameSnapshot.trim();
    final double grams = entry.servingGrams * entry.quantity;
    final double? calories = entry.nutrientsSnapshot.caloriesKcal;
    if (name.isEmpty || name.length > 150) return null;
    if (grams < 1 || grams > 5000) return null;
    if (calories == null || calories < 0 || calories > 20000) return null;
    final int? foodId = serverFoodId(entry.foodId);
    return <String, Object>{
      'name': name,
      'grams': double.parse(grams.toStringAsFixed(1)),
      'calories': double.parse(calories.toStringAsFixed(1)),
      'meal': entry.mealId,
      'date': entry.date.toIso8601String(),
      if (foodId != null) 'foodId': foodId,
    };
  }

  /// `api-13` is the thirteenth food in the backend catalogue, so the server id
  /// is sent back for a food that came from there. A food the user made has no
  /// server id and goes up without one.
  static int? serverFoodId(String? foodId) {
    if (foodId == null) return null;
    if (!foodId.startsWith(serverIdPrefix)) return null;
    return int.tryParse(foodId.substring(serverIdPrefix.length));
  }

  // ------------------------------------------------------------ meal plan ---
  //
  // The plan is the backend's: `GET /api/nutrition/meal-plan` returns the
  // active plan with the day's progress, `POST .../generate` builds one from
  // the dishes picked for each meal, and `PUT .../items/{id}/eaten` marks one
  // eaten or not. Every call falls back to the device's own plan when the
  // server has nothing or cannot be reached, so the screen always has
  // something honest to show.

  @override
  Future<NutritionDayPlan?> getMealPlan(DateTime date) async {
    try {
      final ApiResponse response = await _client.get(
        ApiRoutes.nutritionMealPlan,
      );
      final NutritionDayPlan? remote = planFromServer(response.body);
      if (remote != null) return remote;
    } on ApiException catch (error) {
      // No plan yet (404) or no server: the device answers.
      AppLog.warn('lib/services/api/server_nutrition_repository.dart', error);
    } catch (error) {
      AppLog.warn('lib/services/api/server_nutrition_repository.dart', error);
    }
    return super.getMealPlan(date);
  }

  @override
  Future<NutritionDayPlan> generateMealPlan(DateTime date) async {
    final Map<String, Object>? body = await _generateBody();
    if (body != null) {
      try {
        final ApiResponse response = await _client.post(
          ApiRoutes.nutritionMealPlanGenerate,
          body: body,
          authenticated: true,
        );
        final NutritionDayPlan? remote = planFromServer(response.body);
        if (remote != null) return remote;
      } on ApiException catch (error) {
        AppLog.warn(
          'lib/services/api/server_nutrition_repository.dart',
          error,
        );
      } catch (error) {
        AppLog.warn(
          'lib/services/api/server_nutrition_repository.dart',
          error,
        );
      }
    }
    return super.generateMealPlan(date);
  }

  @override
  Future<NutritionDayPlan> setMealPlanItemEaten({
    required DateTime date,
    required String itemId,
    required bool isEaten,
  }) async {
    // A dish from the server is identified by the server's own row id; a dish
    // from the device's plan has an id of its own and never looks numeric.
    final int? serverItemId = int.tryParse(itemId);
    if (serverItemId != null) {
      try {
        final ApiResponse response = await _client.put(
          ApiRoutes.nutritionMealPlanItem(serverItemId),
          body: <String, Object>{'isEaten': isEaten},
        );
        final NutritionDayPlan? remote = planFromServer(response.body);
        if (remote != null) return remote;
      } on ApiException catch (error) {
        AppLog.warn(
          'lib/services/api/server_nutrition_repository.dart',
          error,
        );
      } catch (error) {
        AppLog.warn(
          'lib/services/api/server_nutrition_repository.dart',
          error,
        );
      }
    }
    return super.setMealPlanItemEaten(
      date: date,
      itemId: itemId,
      isEaten: isEaten,
    );
  }

  /// The generate request the backend expects: the server ids of the dishes
  /// picked for each meal. Null when fewer than three server foods are known,
  /// because a plan needs a dish in every meal.
  Future<Map<String, Object>?> _generateBody() async {
    final List<int> ids = <int>[];
    for (final FoodItem food in (await _cachedFoods()).values) {
      final int? id = serverFoodId(food.id);
      if (id != null) ids.add(id);
    }
    if (ids.length < 3) return null;
    final int perMeal = (ids.length / 3).ceil().clamp(1, 3);
    Map<String, Object> meal(int start) => <String, Object>{
      'foodItemIds': ids.skip(start).take(perMeal).toList(),
    };
    return <String, Object>{
      'breakfast': meal(0),
      'lunch': meal(perMeal),
      'dinner': meal(perMeal * 2),
    };
  }

  /// One `MealPlanDto` as the app's plan, or null when the answer carries no
  /// plan. The server works out which dishes are eaten and how much is left,
  /// so those are read as they arrive rather than recomputed here.
  static NutritionDayPlan? planFromServer(Object? body) {
    if (body is! Map) return null;
    final Object? data = body['data'];
    if (data is! Map) return null;
    final double target = _number(data['targetCalories']) ?? 0;
    final List<NutritionPlanMeal> meals = <NutritionPlanMeal>[];
    final Object? rawMeals = data['meals'];
    if (rawMeals is List) {
      for (final Object? rawMeal in rawMeals) {
        if (rawMeal is! Map) continue;
        final List<NutritionPlanItem> items = <NutritionPlanItem>[];
        final Object? rawItems = rawMeal['items'];
        if (rawItems is List) {
          for (final Object? rawItem in rawItems) {
            if (rawItem is! Map) continue;
            final Object? id = rawItem['id'];
            final Object? name = rawItem['foodName'];
            if (id == null || name is! String || name.trim().isEmpty) continue;
            final Object? foodItemId = rawItem['foodItemId'];
            items.add(
              NutritionPlanItem(
                id: '$id',
                foodId: foodItemId == null
                    ? null
                    : '$serverIdPrefix$foodItemId',
                foodName: name.trim(),
                quantityInGrams: _number(rawItem['quantityInGrams']) ?? 0,
                caloriesKcal: _number(rawItem['calories']) ?? 0,
                proteinG: _number(rawItem['protein']),
                carbsG: _number(rawItem['carbs']),
                fatG: _number(rawItem['fat']),
                isEaten: rawItem['isEaten'] == true,
              ),
            );
          }
        }
        if (items.isEmpty) continue;
        meals.add(
          NutritionPlanMeal(
            mealId: mealIdFromServer('${rawMeal['mealType']}'),
            items: items,
            scheduledTime: rawMeal['scheduledTime'] as String?,
            remindMe: rawMeal['remindMe'] == true,
          ),
        );
      }
    }
    if (meals.isEmpty && target <= 0) return null;
    final Object? createdAt = data['createdAt'];
    return NutritionDayPlan(
      id: 'server_meal_plan',
      createdAt: createdAt is String
          ? (DateTime.tryParse(createdAt) ?? DateTime.now())
          : DateTime.now(),
      targetCaloriesKcal: target,
      consumedCaloriesKcal: _number(data['consumedCalories']) ?? 0,
      meals: meals,
    );
  }

  /// The backend names its meals `Breakfast`, `Lunch`, `Snack` and `Dinner`.
  static String mealIdFromServer(String mealType) {
    switch (mealType.toLowerCase()) {
      case 'breakfast':
        return 'breakfast';
      case 'lunch':
        return 'lunch';
      case 'dinner':
        return 'dinner';
      default:
        return 'snacks';
    }
  }

  @override
  Future<List<FoodItem>> searchFoods(String query) async {
    final List<FoodItem> local = await super.searchFoods(query);
    final List<FoodItem> server = await _searchServer(query);
    if (server.isEmpty) return local;

    final List<FoodItem> merged = <FoodItem>[...server];
    final Set<String> names = server
        .map((FoodItem food) => food.name.toLowerCase())
        .toSet();
    for (final FoodItem food in local) {
      if (names.add(food.name.toLowerCase())) merged.add(food);
    }
    return merged;
  }

  @override
  Future<FoodItem?> getFoodById(String foodId) async {
    final FoodItem? local = await super.getFoodById(foodId);
    if (local != null) return local;
    if (!foodId.startsWith(serverIdPrefix)) return null;
    return (await _cachedFoods())[foodId];
  }

  Future<List<FoodItem>> _searchServer(String query) async {
    try {
      final ApiResponse response = await _client.get(
        ApiRoutes.foodSearch,
        query: <String, String>{'query': query.trim()},
        authenticated: false,
      );
      final Object? body = response.body;
      if (body is! List) return const <FoodItem>[];

      final List<FoodItem> foods = <FoodItem>[];
      for (final Object? item in body) {
        if (item is! Map) continue;
        final FoodItem? food = foodFromServer(Map<String, dynamic>.from(item));
        if (food != null) foods.add(food);
      }
      if (foods.isEmpty) return const <FoodItem>[];
      foods.sort(
        (FoodItem a, FoodItem b) =>
            a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
      await _remember(foods);
      return foods;
    } on ApiException catch (error) {
      // Offline, refused or timed out: the device answers alone.
      AppLog.warn('lib/services/api/server_nutrition_repository.dart', error);
      return const <FoodItem>[];
    } catch (error) {
      AppLog.warn('lib/services/api/server_nutrition_repository.dart', error);
      return const <FoodItem>[];
    }
  }

  /// One row of `GET /api/FoodSearch/foods` as the app's food, or null when the
  /// row cannot describe a food.
  ///
  /// The API carries per-100g values only, which is exactly what
  /// [FoodItem.nutrientsPer100g] holds, and the food then offers the app's
  /// default 100 g serving. The row's category has no field on [FoodItem] and
  /// is dropped; the names are English only.
  static FoodItem? foodFromServer(Map<String, dynamic> json) {
    final Object? id = json['id'];
    final Object? name = json['name'];
    if (id == null) return null;
    if (name is! String || name.trim().isEmpty) return null;
    return FoodItem(
      id: '$serverIdPrefix$id',
      name: name.trim(),
      source: 'server',
      nutrientsPer100g: NutritionValues(
        caloriesKcal: _number(json['caloriesPer100g']),
        proteinG: _number(json['proteinPer100g']),
        carbsG: _number(json['carbsPer100g']),
        fatG: _number(json['fatPer100g']),
      ),
    );
  }

  static double? _number(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim());
    return null;
  }

  Future<Map<String, FoodItem>> _cachedFoods() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(cacheKey);
      if (raw == null || raw.isEmpty) return <String, FoodItem>{};
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map) return <String, FoodItem>{};
      final Map<String, FoodItem> foods = <String, FoodItem>{};
      for (final entry in decoded.entries) {
        final Object? value = entry.value;
        if (value is! Map) continue;
        try {
          foods['${entry.key}'] = FoodItem.fromJson(
            Map<String, dynamic>.from(value),
          );
        } catch (_) {
          // A cache entry the model no longer reads is skipped, not fatal.
        }
      }
      return foods;
    } catch (error) {
      AppLog.warn('lib/services/api/server_nutrition_repository.dart', error);
      return <String, FoodItem>{};
    }
  }

  /// Remembers the foods just seen, so [getFoodById] can find one later.
  Future<void> _remember(List<FoodItem> foods) async {
    try {
      final Map<String, FoodItem> cached = await _cachedFoods();
      for (final FoodItem food in foods) {
        cached.remove(food.id);
        cached[food.id] = food;
      }
      while (cached.length > cacheLimit) {
        cached.remove(cached.keys.first);
      }
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        cacheKey,
        jsonEncode(
          cached.map(
            (String key, FoodItem food) =>
                MapEntry<String, Object?>(key, food.toJson()),
          ),
        ),
      );
    } catch (error) {
      // The cache is a convenience: losing it costs a name, never an entry.
      AppLog.warn('lib/services/api/server_nutrition_repository.dart', error);
    }
  }
}
