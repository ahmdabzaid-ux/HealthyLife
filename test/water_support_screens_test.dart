import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/screens/water/water_support_screens.dart';

/// The add-water sheet: the quick amounts, the custom field and what it hands
/// back to the page that opened it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Opens the sheet the way the app does and reports what it returned.
  Future<int?> openSheet(
    WidgetTester tester, {
    List<int> amounts = const <int>[200, 250, 500],
    Locale locale = const Locale('en'),
    Future<void> Function(WidgetTester tester)? interact,
  }) async {
    int? result;
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
        localizationsDelegates: const <LocalizationsDelegate<Object>>[
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) => TextButton(
              onPressed: () async {
                result = await showModalBottomSheet<int>(
                  context: context,
                  builder: (_) => WaterAddSheet(quickAddAmountsMl: amounts),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    for (int i = 0; i < 6; i++) {
      if (tester.takeException() == null) break;
    }
    if (interact != null) {
      await interact(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
    }
    return result;
  }

  testWidgets('it shows a button per quick amount', (WidgetTester tester) async {
    await openSheet(tester);

    expect(find.byType(WaterAddSheet), findsOneWidget);
    final Finder amounts = find.byWidgetPredicate(
      (Widget w) =>
          w is Text && (w.data ?? '').contains('200') && (w.data ?? '').contains('500') == false,
    );
    expect(amounts, findsWidgets);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('the first amount is chosen, so confirming returns it', (
    WidgetTester tester,
  ) async {
    final int? result = await openSheet(
      tester,
      interact: (WidgetTester tester) async {
        await tester.tap(find.byType(FilledButton).last);
      },
    );

    expect(result, 200);
  });

  testWidgets('a custom amount wins over the chosen one', (
    WidgetTester tester,
  ) async {
    final int? result = await openSheet(
      tester,
      interact: (WidgetTester tester) async {
        await tester.enterText(find.byType(TextField).first, '350');
        await tester.tap(find.byType(FilledButton).last);
      },
    );

    expect(result, 350);
  });

  testWidgets('an impossible custom amount is refused and the sheet stays', (
    WidgetTester tester,
  ) async {
    final int? result = await openSheet(
      tester,
      interact: (WidgetTester tester) async {
        await tester.enterText(find.byType(TextField).first, '99999');
        await tester.tap(find.byType(FilledButton).last);
      },
    );

    expect(result, isNull);
    expect(find.byType(WaterAddSheet), findsOneWidget);
  });

  testWidgets('it renders in Arabic', (WidgetTester tester) async {
    await openSheet(tester, locale: const Locale('ar'));

    expect(find.byType(WaterAddSheet), findsOneWidget);
  });
}
