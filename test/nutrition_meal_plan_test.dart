import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/models/nutrition_models.dart';
import 'package:healthylife/screens/nutrition/nutrition_add_food_sheet.dart';
import 'package:healthylife/screens/nutrition/nutrition_home_screen.dart';
import 'package:healthylife/services/api/server_nutrition_repository.dart';
import 'package:healthylife/services/local_nutrition_repository.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';

import 'support/fake_nutrition_repository.dart';

Widget _app(Widget child, {Locale locale = const Locale('ar')}) => MaterialApp(
  locale: locale,
  localizationsDelegates: const <LocalizationsDelegate<Object>>[
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
  home: child,
);

FoodItem _food(
  String id,
  String name,
  double calories, {
  String? arabic,
  double grams = 100,
}) => FoodItem(
  id: id,
  name: name,
  localizedName: arabic,
  nutrientsPer100g: NutritionValues(caloriesKcal: calories, proteinG: 10),
  servings: <FoodServingOption>[
    FoodServingOption(id: 'serving_$id', label: '${grams.round()} g', grams: grams),
  ],
);

NutritionPlanItem _planItem(
  String id, {
  required String name,
  required double calories,
}) => NutritionPlanItem(
  id: id,
  foodId: 'food_$id',
  foodName: name,
  quantityInGrams: 150,
  caloriesKcal: calories,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SerialQueue.resetForTesting();
  });

  group('the meal plan', () {
    test('a day has no plan until one is generated', () async {
      final repository = LocalNutritionRepository();
      expect(await repository.getMealPlan(DateTime(2026, 12, 12)), isNull);
    });

    test('the plan splits the goal across breakfast, lunch and dinner', () async {
      final repository = LocalNutritionRepository();
      final day = DateTime(2026, 12, 12);
      await repository.saveTargets(
        NutritionTargets(effectiveFrom: DateTime(2020), caloriesKcal: 1800),
      );
      await repository.saveCustomFood(_food('f1', 'Eggs', 150));
      await repository.saveCustomFood(_food('f2', 'Rice', 130));

      final plan = await repository.generateMealPlan(day);

      expect(
        plan.meals.map((meal) => meal.mealId).toList(),
        <String>['breakfast', 'lunch', 'dinner'],
      );
      // The three meals still cover the whole goal between them.
      expect(plan.plannedCaloriesKcal, closeTo(1800, 40));
      for (final meal in plan.meals) {
        expect(meal.items, isNotEmpty);
        for (final item in meal.items) {
          expect(item.quantityInGrams, greaterThan(0));
          expect(item.caloriesKcal, greaterThan(0));
        }
      }
      // The plan is stored, so opening the screen again finds it.
      final stored = await repository.getMealPlan(day);
      expect(stored, isNotNull);
      expect(stored!.meals.length, 3);
    });

    test('no calorie goal and no foods leave the plan empty', () async {
      final repository = LocalNutritionRepository();
      final empty = await repository.generateMealPlan(DateTime(2026, 12, 12));
      expect(empty.isEmpty, isTrue);
      expect(empty.plannedCaloriesKcal, 0);
    });

    test('marking a dish eaten writes the entry, and unmarking removes it', () async {
      final repository = LocalNutritionRepository();
      final day = DateTime(2026, 12, 12);
      await repository.saveTargets(
        NutritionTargets(effectiveFrom: DateTime(2020), caloriesKcal: 1800),
      );
      await repository.saveCustomFood(_food('f1', 'Eggs', 150));
      final plan = await repository.generateMealPlan(day);
      final dish = plan.meals.first.items.first;

      final eaten = await repository.setMealPlanItemEaten(
        date: day,
        itemId: dish.id,
        isEaten: true,
      );

      final marked = eaten.meals.first.items.first;
      expect(marked.isEaten, isTrue);
      expect(eaten.consumedCaloriesKcal, closeTo(dish.caloriesKcal, 0.01));
      final entries = await repository.getEntriesForDate(day);
      expect(entries.length, 1);
      expect(entries.single.foodId, dish.foodId);
      expect(entries.single.mealId, 'breakfast');
      expect(
        entries.single.nutrientsSnapshot.caloriesKcal,
        closeTo(dish.caloriesKcal, 0.01),
      );

      final cleared = await repository.setMealPlanItemEaten(
        date: day,
        itemId: dish.id,
        isEaten: false,
      );

      expect(cleared.meals.first.items.first.isEaten, isFalse);
      expect(await repository.getEntriesForDate(day), isEmpty);
    });

    test('marking the same dish twice keeps one entry', () async {
      final repository = LocalNutritionRepository();
      final day = DateTime(2026, 12, 12);
      await repository.saveTargets(
        NutritionTargets(effectiveFrom: DateTime(2020), caloriesKcal: 1800),
      );
      await repository.saveCustomFood(_food('f1', 'Eggs', 150));
      final plan = await repository.generateMealPlan(day);
      final dish = plan.meals.first.items.first;

      await repository.setMealPlanItemEaten(
        date: day,
        itemId: dish.id,
        isEaten: true,
      );
      await repository.setMealPlanItemEaten(
        date: day,
        itemId: dish.id,
        isEaten: true,
      );

      expect((await repository.getEntriesForDate(day)).length, 1);
    });

    test('what is left never goes below zero', () async {
      final repository = LocalNutritionRepository();
      final day = DateTime(2026, 12, 12);
      await repository.saveTargets(
        NutritionTargets(effectiveFrom: DateTime(2020), caloriesKcal: 1800),
      );
      await repository.saveCustomFood(_food('f1', 'Eggs', 150));
      await repository.generateMealPlan(day);
      await repository.addQuickCalories(
        caloriesKcal: 2400,
        mealId: 'lunch',
        date: day,
      );

      final plan = await repository.getMealPlan(day);
      expect(plan!.consumedCaloriesKcal, 2400);
      expect(plan.remainingCaloriesKcal, 0);
    });

    test('a plan made yesterday starts with nothing eaten today', () async {
      final repository = LocalNutritionRepository();
      final yesterday = DateTime(2026, 12, 11);
      final today = DateTime(2026, 12, 12);
      await repository.saveTargets(
        NutritionTargets(effectiveFrom: DateTime(2020), caloriesKcal: 1800),
      );
      await repository.saveCustomFood(_food('f1', 'Eggs', 150));
      final plan = await repository.generateMealPlan(yesterday);
      await repository.setMealPlanItemEaten(
        date: yesterday,
        itemId: plan.meals.first.items.first.id,
        isEaten: true,
      );

      final fresh = await repository.getMealPlan(today);
      expect(fresh!.meals.first.items.first.isEaten, isFalse);
      expect(fresh.consumedCaloriesKcal, 0);
    });
  });

  group('the plan the backend sends', () {
    Map<String, Object?> serverBody() => <String, Object?>{
      'succeeded': true,
      'message': 'تم توليد خطة الوجبات بنجاح',
      'error': null,
      'data': <String, Object?>{
        'targetCalories': 1850,
        'plannedCalories': 1820.0,
        'notice': null,
        'createdAt': '2026-12-12T01:00:00Z',
        'consumedCalories': 320.0,
        'remainingCalories': 1530.0,
        'meals': <Object?>[
          <String, Object?>{
            'mealType': 'Breakfast',
            'scheduledTime': '08:00',
            'remindMe': true,
            'totalCalories': 320.0,
            'items': <Object?>[
              <String, Object?>{
                'id': 41,
                'foodItemId': 13,
                'foodName': 'Oats with milk',
                'quantityInGrams': 210.0,
                'calories': 320.0,
                'protein': 12.0,
                'carbs': 48.0,
                'fat': 9.0,
                'isEaten': true,
              },
            ],
          },
          <String, Object?>{
            'mealType': 'Lunch',
            'scheduledTime': '14:00',
            'remindMe': false,
            'totalCalories': 410.0,
            'items': <Object?>[
              <String, Object?>{
                'id': 42,
                'foodItemId': 14,
                'foodName': 'Grilled chicken',
                'quantityInGrams': 250.0,
                'calories': 410.0,
                'protein': 40.0,
                'carbs': 0.0,
                'fat': 12.0,
                'isEaten': false,
              },
            ],
          },
        ],
      },
    };

    test('the plan reads the meals, the dishes and the progress', () {
      final plan = ServerNutritionRepository.planFromServer(serverBody());

      expect(plan, isNotNull);
      expect(plan!.targetCaloriesKcal, 1850);
      expect(plan.consumedCaloriesKcal, 320);
      expect(plan.remainingCaloriesKcal, 1530);
      expect(plan.meals.map((meal) => meal.mealId).toList(), <String>[
        'breakfast',
        'lunch',
      ]);
      final breakfast = plan.meals.first;
      expect(breakfast.scheduledTime, '08:00');
      expect(breakfast.isEaten, isTrue);
      expect(breakfast.items.single.id, '41');
      expect(breakfast.items.single.foodId, 'api-13');
      expect(breakfast.items.single.quantityInGrams, 210);
      expect(plan.meals.last.isEaten, isFalse);
      expect(plan.firstNotEaten?.foodName, 'Grilled chicken');
    });

    test('an answer with no plan is no plan', () {
      expect(ServerNutritionRepository.planFromServer(null), isNull);
      expect(
        ServerNutritionRepository.planFromServer(<String, Object?>{
          'succeeded': false,
          'message': 'لا توجد خطة وجبات حالية، ولد خطة جديدة',
          'data': null,
        }),
        isNull,
      );
    });

    test('the backend meal names map to the app meals', () {
      expect(ServerNutritionRepository.mealIdFromServer('Breakfast'), 'breakfast');
      expect(ServerNutritionRepository.mealIdFromServer('Lunch'), 'lunch');
      expect(ServerNutritionRepository.mealIdFromServer('Dinner'), 'dinner');
      expect(ServerNutritionRepository.mealIdFromServer('Snack'), 'snacks');
    });
  });

  group('the plan on screen', () {
    FakeNutritionRepository repositoryWithPlan() {
      final repository = FakeNutritionRepository(
        targets: NutritionTargets(
          effectiveFrom: DateTime(2020),
          caloriesKcal: 900,
        ),
      );
      repository.plan = NutritionDayPlan(
        id: 'plan_1',
        createdAt: DateTime(2026, 12, 12),
        targetCaloriesKcal: 900,
        meals: <NutritionPlanMeal>[
          NutritionPlanMeal(
            mealId: 'breakfast',
            items: <NutritionPlanItem>[
              _planItem('i1', name: 'شوفان باللبن', calories: 320),
            ],
          ),
          NutritionPlanMeal(
            mealId: 'lunch',
            items: <NutritionPlanItem>[
              _planItem('i2', name: 'فراخ مشوية', calories: 410),
            ],
          ),
        ],
      );
      return repository;
    }

    testWidgets('the log opens with what is left today and the next dish', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(430, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(NutritionHomeScreen(repository: repositoryWithPlan())),
      );
      await tester.pumpAndSettle();

      expect(find.text('المتبقي اليوم'), findsOneWidget);
      expect(find.text('900'), findsOneWidget);
      expect(find.text('سعرة متبقية'), findsOneWidget);
      expect(find.text('مقترح لك'), findsOneWidget);
      expect(find.text('شوفان باللبن'), findsOneWidget);
      // The number is not repeated inside the calories card any more.
      expect(find.text('المتبقي'), findsNothing);
      expect(find.text('وجباتي'), findsOneWidget);
      expect(find.text('خطة اليوم'), findsOneWidget);
    });

    testWidgets('the plan tab lists the meals and marks a meal eaten', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(430, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final repository = repositoryWithPlan();
      await tester.pumpWidget(_app(NutritionHomeScreen(repository: repository)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('خطة اليوم'));
      await tester.pumpAndSettle();

      expect(find.text('فراخ مشوية'), findsOneWidget);
      expect(find.text('علّم'), findsNWidgets(2));

      await tester.tap(find.text('علّم').first);
      await tester.pumpAndSettle();

      expect(repository.eatenChanges, <String>['i1:true']);
      expect(find.text('تم الأكل'), findsOneWidget);
    });

    testWidgets('the plan says why there is nothing to plan yet', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(430, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(
          NutritionHomeScreen(
            repository: FakeNutritionRepository(
              targets: NutritionTargets(
                effectiveFrom: DateTime(2020),
                caloriesKcal: 900,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('خطة اليوم'));
      await tester.pumpAndSettle();

      expect(find.text('لا توجد خطة لهذا اليوم بعد'), findsOneWidget);
      expect(
        find.text('أضف طعامًا تأكله، وستُبنى الخطة من قائمتك.'),
        findsOneWidget,
      );
      expect(find.text('اعمل خطة'), findsOneWidget);
    });
  });

  testWidgets('the add food sheet offers the barcode as a fourth way', (
    WidgetTester tester,
  ) async {
    NutritionAddFoodChoice? picked;
    await tester.pumpWidget(
      _app(
        Scaffold(
          body: Builder(
            builder: (BuildContext context) => TextButton(
              onPressed: () async {
                picked = await showNutritionAddFoodSheet(
                  context,
                  mealId: 'breakfast',
                  date: DateTime(2026, 12, 12),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('الباركود'), findsOneWidget);
    expect(find.text('امسح باركود المنتج، أو اكتب رقمه'), findsOneWidget);

    await tester.tap(find.text('الباركود'));
    await tester.pumpAndSettle();

    expect(picked, NutritionAddFoodChoice.barcode);
  });
}
