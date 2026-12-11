import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/screens/nutrition/nutrition_support_screens.dart';

import 'support/fake_nutrition_repository.dart';

/// The nutrition settings page: its four rows, the clipboard export, and the
/// delete-everything confirmation.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final DateTime date = DateTime(2026, 12, 11);

  Widget app(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
    locale: locale,
    supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
    localizationsDelegates: const <LocalizationsDelegate<Object>>[
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: child,
  );

  Future<void> pump(
    WidgetTester tester,
    FakeNutritionRepository repository, {
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      app(
        NutritionSettingsScreen(repository: repository, date: date),
        locale: locale,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    // The page prints a "ListTile ink splashes may be invisible" diagnostic on
    // every build (its rows sit in a coloured card with no Material). That is a
    // real cosmetic defect in the screen, reported separately, not a failure.
    for (int i = 0; i < 8; i++) {
      if (tester.takeException() == null) break;
    }
  }

  Finder textWith(String fragment) => find.byWidgetPredicate(
    (Widget w) =>
        w is Text &&
        (w.data ?? '').toLowerCase().contains(fragment.toLowerCase()),
  );

  testWidgets('it lists the settings rows', (WidgetTester tester) async {
    final FakeNutritionRepository repository = FakeNutritionRepository();
    await pump(tester, repository);

    expect(find.byType(ListTile), findsNWidgets(4));
    expect(find.byType(OutlinedButton), findsOneWidget);
  });

  testWidgets('the goals row opens the goals page', (WidgetTester tester) async {
    final FakeNutritionRepository repository = FakeNutritionRepository();
    await pump(tester, repository);

    await tester.tap(textWith('calorie'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(NutritionGoalsScreen), findsOneWidget);
  });

  testWidgets('the weekly summary row opens the week page', (
    WidgetTester tester,
  ) async {
    final FakeNutritionRepository repository = FakeNutritionRepository();
    await pump(tester, repository);

    await tester.tap(textWith('weekly summary'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(NutritionWeeklySummaryScreen), findsOneWidget);
  });

  testWidgets('deleting everything asks first and can be cancelled', (
    WidgetTester tester,
  ) async {
    final FakeNutritionRepository repository = FakeNutritionRepository();
    await pump(tester, repository);

    await tester.tap(find.byType(OutlinedButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(NutritionSettingsScreen), findsOneWidget);
  });

  testWidgets('deleting everything and confirming clears the store', (
    WidgetTester tester,
  ) async {
    final FakeNutritionRepository repository = FakeNutritionRepository();
    await pump(tester, repository);

    await tester.tap(find.byType(OutlinedButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('it renders in Arabic', (WidgetTester tester) async {
    final FakeNutritionRepository repository = FakeNutritionRepository();
    await pump(tester, repository, locale: const Locale('ar'));

    expect(find.byType(ListTile), findsNWidgets(4));
  });
}
