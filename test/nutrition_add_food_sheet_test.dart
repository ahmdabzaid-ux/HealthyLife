import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/services/storage/secure_store.dart';

import 'package:healthylife/models/nutrition_models.dart';
import 'package:healthylife/screens/nutrition/nutrition_add_food_sheet.dart';
import 'package:healthylife/screens/nutrition/nutrition_home_screen.dart';
import 'package:healthylife/services/local_nutrition_repository.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';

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

/// A page whose button opens the sheet, so the sheet's own result can be read.
Widget _opener(
  void Function(NutritionAddFoodChoice?) onResult, {
  Locale locale = const Locale('ar'),
}) => _app(
  Scaffold(
    body: Builder(
      builder: (context) => TextButton(
        onPressed: () async {
          onResult(
            await showNutritionAddFoodSheet(
              context,
              mealId: 'breakfast',
              date: DateTime(2026, 12, 7),
            ),
          );
        },
        child: const Text('open'),
      ),
    ),
  ),
  locale: locale,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SerialQueue.resetForTesting();
  });

  testWidgets('the sheet offers the three ways to add food, in Arabic', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_opener((_) {}));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('إضافة طعام'), findsOneWidget);
    expect(find.text('إضافة إلى الفطار · 7 ديسمبر 2026'), findsOneWidget);
    expect(find.text('صوّر أكلك'), findsOneWidget);
    expect(find.text('ابحث عن طعام'), findsOneWidget);
    expect(find.text('إدخال يدوي'), findsOneWidget);
    expect(find.text('إلغاء'), findsOneWidget);
  });

  testWidgets('the sheet follows the app language', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_opener((_) {}, locale: const Locale('en')));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Add Food'), findsOneWidget);
    expect(find.text('Add to Breakfast · Dec 7, 2026'), findsOneWidget);
    expect(find.text('Take a photo'), findsOneWidget);
    expect(find.text('Search for food'), findsOneWidget);
    expect(find.text('Enter manually'), findsOneWidget);
  });

  testWidgets('picking a way closes the sheet and reports the choice', (
    WidgetTester tester,
  ) async {
    NutritionAddFoodChoice? picked;
    await tester.pumpWidget(_opener((choice) => picked = choice));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('إدخال يدوي'));
    await tester.pumpAndSettle();

    expect(picked, NutritionAddFoodChoice.manual);
    expect(find.text('إضافة طعام'), findsNothing);
  });

  testWidgets('cancel closes the sheet without a choice', (
    WidgetTester tester,
  ) async {
    NutritionAddFoodChoice? picked;
    var opened = 0;
    await tester.pumpWidget(
      _opener((choice) {
        opened++;
        picked = choice;
      }),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();

    expect(opened, 1);
    expect(picked, isNull);
  });

  test('a photo taken for a meal is stored with the entry', () async {
    final repository = LocalNutritionRepository();
    final day = DateTime(2026, 12, 7);
    await repository.addQuickCalories(
      caloriesKcal: 420,
      mealId: 'breakfast',
      date: day,
      note: 'Pasta',
      photoPath: '/tmp/meal.jpg',
    );

    final entries = await repository.getEntriesForDate(day);
    expect(entries.single.photoPath, '/tmp/meal.jpg');
    expect(entries.single.foodNameSnapshot, 'Pasta');
    // The path survives a save and a reload of the stored JSON.
    expect(
      NutritionLogEntry.fromJson(entries.single.toJson()).photoPath,
      '/tmp/meal.jpg',
    );
  });

  test(
    'a meal photo is saved straight away with the calories unknown',
    () async {
      final repository = LocalNutritionRepository();
      final day = DateTime(2026, 12, 7);
      final entry = await repository.addPhotoEntry(
        mealId: 'lunch',
        date: day,
        photoPath: '/tmp/meal.jpg',
      );

      expect(entry.nutrientsSnapshot.caloriesKcal, isNull);
      expect(entry.photoPath, '/tmp/meal.jpg');
      final entries = await repository.getEntriesForDate(day);
      expect(entries.single.photoPath, '/tmp/meal.jpg');
      expect(entries.single.nutrientsSnapshot.caloriesKcal, isNull);
    },
  );

  testWidgets('a meal saved from a photo says analysis is not available', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final repository = LocalNutritionRepository();
    await repository.addPhotoEntry(
      mealId: 'breakfast',
      date: nutritionDateOnly(DateTime.now()),
      photoPath: '/tmp/meal.jpg',
    );

    await tester.pumpWidget(
      _app(NutritionHomeScreen(repository: repository, onBack: () {})),
    );
    await tester.pumpAndSettle();

    expect(find.text('التحليل غير متاح'), findsOneWidget);
    // Twice: the entry's own row, and the "what's left today" card, which
    // offers the last logged dish when there is no plan.
    expect(find.text('وجبة بصورة'), findsWidgets);
  });

  testWidgets(
    'the + on a meal card opens the sheet instead of the search page',
    (WidgetTester tester) async {
      // Tall enough for the meal cards to be laid out below the summary cards.
      tester.view.physicalSize = const Size(390, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(
          NutritionHomeScreen(
            repository: LocalNutritionRepository(),
            onBack: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('إضافة طعام').first);
      await tester.pumpAndSettle();

      expect(find.text('صوّر أكلك'), findsOneWidget);
      expect(find.text('ابحث عن طعام'), findsOneWidget);
      expect(find.text('إدخال يدوي'), findsOneWidget);
    },
  );
}
