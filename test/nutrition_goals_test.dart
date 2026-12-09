import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/serial_queue.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/services/storage/secure_store.dart';

import 'package:healthylife/models/nutrition_models.dart';
import 'package:healthylife/screens/nutrition/nutrition_support_screens.dart';
import 'package:healthylife/services/local_nutrition_repository.dart';

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: const <LocalizationsDelegate<Object>>[
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
  home: child,
);

List<TextFormField> _fields(WidgetTester tester) =>
    tester.widgetList<TextFormField>(find.byType(TextFormField)).toList();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    SerialQueue.resetForTesting();
  });

  testWidgets('switching to percentages converts the gram targets', (
    WidgetTester tester,
  ) async {
    final now = DateTime.now();
    final repository = LocalNutritionRepository();
    await repository.saveTargets(
      NutritionTargets(
        effectiveFrom: nutritionDateOnly(now),
        caloriesKcal: 2000,
        proteinG: 150,
        carbsG: 200,
        fatG: 60,
        macroTargetMode: 'grams',
      ),
    );

    await tester.pumpWidget(
      _app(NutritionGoalsScreen(repository: repository, date: now)),
    );
    await tester.pumpAndSettle();

    expect(_fields(tester)[1].controller!.text, '150');

    await tester.tap(find.text('% of calories'));
    await tester.pumpAndSettle();

    final fields = _fields(tester);
    // 150 g of protein at 4 kcal/g out of 2000 kcal is 30%.
    expect(fields[1].controller!.text, '30');
    // 200 g of carbs is 40%.
    expect(fields[2].controller!.text, '40');
    // 60 g of fat at 9 kcal/g is 27%.
    expect(fields[3].controller!.text, '27');
  });

  testWidgets('a calorie goal of zero is refused', (WidgetTester tester) async {
    final now = DateTime.now();
    final repository = LocalNutritionRepository();

    // Tall enough for the save button to be laid out.
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(NutritionGoalsScreen(repository: repository, date: now)),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, '0');
    await tester.tap(find.text('Save Goals'));
    await tester.pumpAndSettle();

    expect(
      find.text('Enter a calorie goal above 0, or leave it blank for no goal.'),
      findsOneWidget,
    );
    final targets = await repository.getTargetsForDate(now);
    expect(targets.caloriesKcal, isNull);
  });
}
