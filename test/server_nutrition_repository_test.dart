import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/nutrition_models.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/api/api_client.dart';
import 'package:healthylife/services/api/api_config.dart';
import 'package:healthylife/services/api/server_nutrition_repository.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const ApiConfig _config = ApiConfig(baseUrl: 'https://api.test');

const Map<String, Object?> _apple = <String, Object?>{
  'id': 13,
  'name': 'Apple',
  'category': 'Snack',
  'caloriesPer100g': 52,
  'proteinPer100g': 0.3,
  'carbsPer100g': 14,
  'fatPer100g': 0.2,
};

const Map<String, Object?> _eggs = <String, Object?>{
  'id': 3,
  'name': 'Eggs',
  'category': 'Breakfast',
  'caloriesPer100g': 155,
  'proteinPer100g': 13,
  'carbsPer100g': 1.1,
  'fatPer100g': 11,
};

class _Calls {
  final List<http.Request> requests = <http.Request>[];

  ApiClient client({int status = 200, Object? body, bool throws = false}) =>
      ApiClient(
        config: _config,
        httpClient: MockClient((http.Request request) async {
          requests.add(request);
          if (throws) throw http.ClientException('offline');
          return http.Response(
            jsonEncode(body ?? <Object?>[_apple, _eggs]),
            status,
            headers: <String, String>{
              'content-type': 'application/json; charset=utf-8',
            },
          );
        }),
      );
}

FoodItem _customFood(String name) => FoodItem(
  id: 'custom-1',
  name: name,
  isCustom: true,
  nutrientsPer100g: const NutritionValues(caloriesKcal: 300),
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    AccountScope.set(null);
  });

  tearDown(() => AccountScope.set(null));

  test('the server catalogue becomes the app food, per 100 g', () async {
    final _Calls calls = _Calls();
    final ServerNutritionRepository repository = ServerNutritionRepository(
      client: calls.client(body: <Object?>[_apple]),
    );

    final List<FoodItem> foods = await repository.searchFoods('apple');

    expect(foods.length, 1);
    final FoodItem apple = foods.single;
    expect(apple.id, 'api-13');
    expect(apple.name, 'Apple');
    expect(apple.source, 'server');
    expect(apple.nutrientsPer100g.caloriesKcal, 52);
    expect(apple.nutrientsPer100g.proteinG, 0.3);
    expect(apple.nutrientsPer100g.carbsG, 14);
    expect(apple.nutrientsPer100g.fatG, 0.2);
    // The API carries per-100g values, so the default 100 g serving is right.
    expect(apple.effectiveServings.single.grams, 100);
  });

  test('the query goes to the server and no token is needed', () async {
    final _Calls calls = _Calls();
    final ServerNutritionRepository repository = ServerNutritionRepository(
      client: calls.client(),
    );

    await repository.searchFoods(' apple ');

    final http.Request request = calls.requests.single;
    expect(request.method, 'GET');
    expect(request.url.path, '/api/FoodSearch/foods');
    expect(request.url.queryParameters['query'], 'apple');
    expect(request.headers.containsKey('Authorization'), isFalse);
  });

  test('the user own foods stay in the results', () async {
    final _Calls calls = _Calls();
    final ServerNutritionRepository repository = ServerNutritionRepository(
      client: calls.client(body: <Object?>[_apple]),
    );
    await repository.saveCustomFood(_customFood('Apple Pie'));

    final List<FoodItem> foods = await repository.searchFoods('apple');

    expect(foods.map((FoodItem food) => food.name), <String>[
      'Apple',
      'Apple Pie',
    ]);
  });

  test('a name the server already returned is not listed twice', () async {
    final _Calls calls = _Calls();
    final ServerNutritionRepository repository = ServerNutritionRepository(
      client: calls.client(body: <Object?>[_apple]),
    );
    await repository.saveCustomFood(_customFood('Apple'));

    final List<FoodItem> foods = await repository.searchFoods('apple');

    expect(foods.length, 1);
    expect(foods.single.id, 'api-13');
  });

  test('a refused request leaves the local search exactly as it was', () async {
    final _Calls calls = _Calls();
    final ServerNutritionRepository repository = ServerNutritionRepository(
      client: calls.client(status: 500),
    );
    await repository.saveCustomFood(_customFood('Apple Pie'));

    final List<FoodItem> foods = await repository.searchFoods('apple');

    expect(foods.map((FoodItem food) => food.name), <String>['Apple Pie']);
  });

  test('no network is the same as a refusal', () async {
    final _Calls calls = _Calls();
    final ServerNutritionRepository repository = ServerNutritionRepository(
      client: calls.client(throws: true),
    );
    await repository.saveCustomFood(_customFood('Apple Pie'));

    final List<FoodItem> foods = await repository.searchFoods('apple');

    expect(foods.map((FoodItem food) => food.name), <String>['Apple Pie']);
  });

  test('an answer that is not a list is ignored', () async {
    final _Calls calls = _Calls();
    final ServerNutritionRepository repository = ServerNutritionRepository(
      client: calls.client(body: <String, Object?>{'succeeded': true}),
    );
    await repository.saveCustomFood(_customFood('Apple Pie'));

    final List<FoodItem> foods = await repository.searchFoods('apple');

    expect(foods.map((FoodItem food) => food.name), <String>['Apple Pie']);
  });

  test('a food picked from the server is found by id afterwards', () async {
    final _Calls calls = _Calls();
    final ServerNutritionRepository repository = ServerNutritionRepository(
      client: calls.client(body: <Object?>[_apple]),
    );
    await repository.searchFoods('apple');

    expect((await repository.getFoodById('api-13'))?.name, 'Apple');

    // A later run of the app: a new repository, the same device.
    final ServerNutritionRepository next = ServerNutritionRepository(
      client: _Calls().client(status: 500),
    );
    expect((await next.getFoodById('api-13'))?.name, 'Apple');
  });

  test('an id the device does not know is still null', () async {
    final _Calls calls = _Calls();
    final ServerNutritionRepository repository = ServerNutritionRepository(
      client: calls.client(),
    );

    expect(await repository.getFoodById('api-999'), isNull);
    expect(await repository.getFoodById('missing'), isNull);
  });

  test('an empty query still lists the catalogue', () async {
    final _Calls calls = _Calls();
    final ServerNutritionRepository repository = ServerNutritionRepository(
      client: calls.client(),
    );

    final List<FoodItem> foods = await repository.searchFoods('');

    expect(foods.map((FoodItem food) => food.name), <String>['Apple', 'Eggs']);
    expect(calls.requests.single.url.queryParameters['query'], '');
  });
}
