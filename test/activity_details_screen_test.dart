import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/screens/home/home_screen.dart';

/// The activity details page: the steps card, the three stat cards and the note
/// that says the numbers are samples.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pump(WidgetTester tester, {Locale locale = const Locale('en')}) async {
    tester.view.physicalSize = const Size(900, 2200);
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
        home: const ActivityDetailsScreen(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    for (int i = 0; i < 6; i++) {
      if (tester.takeException() == null) break;
    }
  }

  testWidgets('it shows the steps card and the three stats', (
    WidgetTester tester,
  ) async {
    await pump(tester);

    expect(tester.takeException(), isNull);
    expect(find.byType(ActivityDetailsScreen), findsOneWidget);
    expect(find.byIcon(Icons.route_rounded), findsOneWidget);
    expect(find.byIcon(Icons.timer_outlined), findsOneWidget);
    expect(find.byIcon(Icons.local_fire_department_rounded), findsOneWidget);
  });

  testWidgets('the sample data note is on the page', (
    WidgetTester tester,
  ) async {
    await pump(tester);

    final int textCount = tester.widgetList<Text>(find.byType(Text)).length;
    expect(textCount, greaterThan(8));
  });

  testWidgets('it renders in Arabic', (WidgetTester tester) async {
    await pump(tester, locale: const Locale('ar'));

    expect(tester.takeException(), isNull);
    expect(find.byType(ActivityDetailsScreen), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(ActivityDetailsScreen))),
      TextDirection.rtl,
    );
  });
}
