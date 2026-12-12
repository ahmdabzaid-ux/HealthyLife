import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/nutrition_models.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/api/api_client.dart';
import 'package:healthylife/services/api/api_config.dart';
import 'package:healthylife/services/api/api_sync.dart';
import 'package:healthylife/services/api/server_nutrition_repository.dart';
import 'package:healthylife/services/api/server_pull.dart';
import 'package:healthylife/services/auth_service.dart';
import 'package:healthylife/services/local_nutrition_repository.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const ApiConfig _config = ApiConfig(baseUrl: 'https://api.test');

const Account _account = Account(
  id: 'user-42',
  email: 'a@b.com',
  fullName: 'Ahmed Abouzeid',
  phoneNumber: '01013540817',
  dateOfBirth: '2004-05-06',
  salt: '',
  passwordHash: '',
  createdAt: '2026-12-11T00:00:00',
);

class _FakeAuth implements AuthService {
  _FakeAuth(this.account);

  final Account? account;

  @override
  Account? get currentAccount => account;

  @override
  bool get isServerConnected => true;

  @override
  Duration get pauseRemaining => Duration.zero;

  @override
  String? lastSessionIssue;

  @override
  void clearSessionIssue() => lastSessionIssue = null;

  @override
  Future<Account?> restoreSession() async => account;

  @override
  Future<AuthResult> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) async => const AuthResult(ok: false);

  @override
  Future<AuthResult> signUp({
    required String firstName,
    required String lastName,
    required String email,
    required String phoneNumber,
    required String dateOfBirth,
    required String password,
  }) async => const AuthResult(ok: false);

  @override
  Future<AuthResult> verifyRegistrationOtp({
    required String email,
    required String otp,
  }) async => const AuthResult(ok: false);

  @override
  Future<AuthResult> resendRegistrationOtp({required String email}) async =>
      const AuthResult(ok: false);

  @override
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async => false;

  @override
  Future<void> signOut() async {}

  @override
  Future<bool> deleteCurrentAccount({required String password}) async => false;
}

http.Response _ok(Object? data) => http.Response(
  jsonEncode(<String, Object?>{
    'succeeded': true,
    'message': 'تمت العملية بنجاح',
    'error': null,
    'data': data,
  }),
  200,
  headers: <String, String>{'content-type': 'application/json; charset=utf-8'},
);

class _Server {
  final Map<String, http.Response> responses = <String, http.Response>{};
  final List<http.Request> requests = <http.Request>[];

  ApiClient get client => ApiClient(
    config: _config,
    httpClient: MockClient((http.Request request) async {
      requests.add(request);
      return responses[request.url.path] ?? _ok(null);
    }),
  );

  ApiSync get sync => ApiSync(client: client);
}

const FoodItem _koshari = FoodItem(
  id: 'custom-koshari',
  name: 'Koshari',
  isCustom: true,
  nutrientsPer100g: NutritionValues(
    caloriesKcal: 370,
    proteinG: 15,
    carbsG: 63,
    fatG: 7,
  ),
);

const FoodServingOption _hundredGrams = FoodServingOption(
  id: 'grams-100',
  label: '100 g',
  grams: 100,
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SecureStore.instance = InMemorySecureStore();
    AccountScope.set(null);
    AuthService.instance = _FakeAuth(_account);
  });

  tearDown(() {
    AuthService.instance = LocalAuthService();
    ApiSync.instance = ApiSync();
    AccountScope.set(null);
  });

  test('a logged food is posted with its name, grams, calories and meal', () async {
    final _Server server = _Server();
    final ServerNutritionRepository repository = ServerNutritionRepository(
      client: server.client,
      sync: server.sync,
    );

    await repository.addFoodEntry(
      food: _koshari,
      serving: _hundredGrams,
      quantity: 1.5,
      mealId: 'lunch',
      date: DateTime(2026, 12, 11),
    );

    final http.Request request = server.requests.single;
    expect(request.method, 'POST');
    expect(request.url.path, '/api/food-log');
    final Map<String, dynamic> body =
        jsonDecode(request.body) as Map<String, dynamic>;
    expect(body['name'], 'Koshari');
    expect(body['grams'], 150.0);
    expect(body['calories'], 555.0);
    expect(body['meal'], 'lunch');
    expect(body['date'], startsWith('2026-12-11T00:00:00'));
    // A food the user made has no server id.
    expect(body.containsKey('foodId'), isFalse);

    // The entry is on the device either way.
    final entries = await repository.getEntriesForDate(DateTime(2026, 12, 11));
    expect(entries.single.foodNameSnapshot, 'Koshari');
  });

  test('a food from the catalogue carries its server id back', () async {
    final _Server server = _Server();
    final ServerNutritionRepository repository = ServerNutritionRepository(
      client: server.client,
      sync: server.sync,
    );

    await repository.addFoodEntry(
      food: const FoodItem(
        id: 'api-13',
        name: 'Apple',
        source: 'server',
        nutrientsPer100g: NutritionValues(caloriesKcal: 52),
      ),
      serving: _hundredGrams,
      quantity: 1,
      mealId: 'snack',
      date: DateTime(2026, 12, 11),
    );

    final Map<String, dynamic> body =
        jsonDecode(server.requests.single.body) as Map<String, dynamic>;
    expect(body['foodId'], 13);
    expect(body['name'], 'Apple');
  });

  test('an entry the API cannot describe is kept on the device', () {
    // A quick-calories entry has no portion in grams, and a photo entry has no
    // calories yet.
    expect(
      ServerNutritionRepository.logBody(
        NutritionLogEntry(
          id: 'quick-1',
          foodNameSnapshot: 'Coffee',
          mealId: 'breakfast',
          date: DateTime(2026, 12, 11),
          loggedAt: DateTime(2026, 12, 11, 9),
          servingLabelSnapshot: '1 entry',
          servingGrams: 0,
          quantity: 1,
          nutrientsSnapshot: const NutritionValues(caloriesKcal: 90),
          isQuickCalories: true,
        ),
      ),
      isNull,
    );
    expect(
      ServerNutritionRepository.logBody(
        NutritionLogEntry(
          id: 'photo-1',
          foodNameSnapshot: 'Photo meal',
          mealId: 'lunch',
          date: DateTime(2026, 12, 11),
          loggedAt: DateTime(2026, 12, 11, 13),
          servingLabelSnapshot: '1 entry',
          servingGrams: 0,
          quantity: 1,
          nutrientsSnapshot: const NutritionValues(),
          photoPath: '/tmp/meal.jpg',
        ),
      ),
      isNull,
    );
  });

  test('with nobody signed in the meal stays on the device', () async {
    AuthService.instance = _FakeAuth(null);
    final _Server server = _Server();
    final ServerNutritionRepository repository = ServerNutritionRepository(
      client: server.client,
      sync: server.sync,
    );

    await repository.addFoodEntry(
      food: _koshari,
      serving: _hundredGrams,
      quantity: 1,
      mealId: 'dinner',
      date: DateTime(2026, 12, 11),
    );

    expect(server.requests, isEmpty);
    expect(
      (await repository.getEntriesForDate(DateTime(2026, 12, 11))).length,
      1,
    );
  });

  test('a refused post keeps the meal on the device', () async {
    final _Server server = _Server();
    server.responses['/api/food-log'] = http.Response('', 500);
    final ServerNutritionRepository repository = ServerNutritionRepository(
      client: server.client,
      sync: server.sync,
    );

    await repository.addFoodEntry(
      food: _koshari,
      serving: _hundredGrams,
      quantity: 1,
      mealId: 'lunch',
      date: DateTime(2026, 12, 11),
    );

    expect(
      (await repository.getEntriesForDate(DateTime(2026, 12, 11))).length,
      1,
    );
  });

  test('food-log rows come in once and are not added twice', () async {
    final _Server server = _Server();
    final DateTime day = DateTime(2026, 12, 10);
    server.responses['/api/food-log'] = _ok(<Object?>[
      <String, Object?>{
        'id': 1,
        'date': day.toUtc().toIso8601String(),
        'meal': 'lunch',
        'name': 'Koshari',
        'grams': 400.0,
        'calories': 550.0,
      },
    ]);

    final ServerPull pull = ServerPull(
      client: server.client,
      nutrition: LocalNutritionRepository(),
    );

    final PullReport first = await pull.pullAll();
    expect(first.nutritionEntries, 1);
    final entries = await LocalNutritionRepository().getEntriesForDate(day);
    expect(entries.length, 1);
    expect(entries.single.foodNameSnapshot, 'Koshari');
    expect(entries.single.mealId, 'lunch');
    expect(entries.single.nutrientsSnapshot.caloriesKcal, 550);
    expect(entries.single.servingGrams, 400);
    expect(entries.single.servingLabelSnapshot, '400 g');

    final PullReport second = await pull.pullAll();
    expect(second.nutritionEntries, 0);
    expect(
      (await LocalNutritionRepository().getEntriesForDate(day)).length,
      1,
    );
  });

  test('a meal logged here is matched, not doubled', () async {
    final _Server server = _Server();
    final DateTime day = DateTime(2026, 12, 10);
    final LocalNutritionRepository local = LocalNutritionRepository();
    await local.addFoodEntry(
      food: _koshari,
      serving: _hundredGrams,
      quantity: 4,
      mealId: 'lunch',
      date: day,
    );
    server.responses['/api/food-log'] = _ok(<Object?>[
      <String, Object?>{
        'id': 2,
        'date': day.toUtc().toIso8601String(),
        'meal': 'lunch',
        'name': 'Koshari',
        'grams': 400.0,
        'calories': 1480.0,
      },
    ]);

    final PullReport report = await ServerPull(
      client: server.client,
      nutrition: local,
    ).pullAll();

    expect(report.nutritionEntries, 0);
    expect((await local.getEntriesForDate(day)).length, 1);
  });

  test('the food log is asked for the last thirty days', () async {
    final _Server server = _Server();

    await ServerPull(
      client: server.client,
      nutrition: LocalNutritionRepository(),
    ).pullAll();

    final http.Request request = server.requests.firstWhere(
      (http.Request r) => r.url.path == '/api/food-log',
    );
    final DateTime from = DateTime.parse(request.url.queryParameters['from']!);
    final DateTime to = DateTime.parse(request.url.queryParameters['to']!);
    expect(to.difference(from).inDays, greaterThanOrEqualTo(30));
  });
}
