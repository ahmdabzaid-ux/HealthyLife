import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../models/nutrition_models.dart';
import '../account_scope.dart';
import '../app_feedback.dart';
import '../local_nutrition_repository.dart';
import 'api_client.dart';
import 'api_exception.dart';
import 'api_routes.dart';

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
  ServerNutritionRepository({super.storageScope, ApiClient? client})
    : _clientOverride = client;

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

  /// Read on each call, so the repository always uses the client in force.
  ApiClient get _client => _clientOverride ?? ApiClient.shared;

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
