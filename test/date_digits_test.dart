import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:healthylife/app/latin_digits_localizations.dart';

final RegExp _arabicIndic = RegExp('[٠-٩۰-۹]');

Widget _app({Locale locale = const Locale('ar')}) => MaterialApp(
  locale: locale,
  localizationsDelegates: const <LocalizationsDelegate<Object>>[
    LatinDigitsMaterialLocalizationsDelegate(),
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
  home: Builder(
    builder: (BuildContext context) => Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () => showDatePicker(
            context: context,
            initialDate: DateTime(2006, 12, 7),
            firstDate: DateTime(1900),
            lastDate: DateTime(2100),
          ),
          child: const Text('open'),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('an Arabic date keeps its words and uses Latin digits', (
    WidgetTester tester,
  ) async {
    final MaterialLocalizations inner = await GlobalMaterialLocalizations
        .delegate
        .load(const Locale('ar'));
    final LatinDigitsMaterialLocalizations localizations =
        LatinDigitsMaterialLocalizations(inner);

    expect(localizations.formatMonthYear(DateTime(2006, 12, 7)), 'ديسمبر 2006');
    expect(localizations.formatYear(DateTime(2006, 12, 7)), '2006');
    expect(
      _arabicIndic.hasMatch(localizations.formatMonthYear(DateTime.now())),
      isFalse,
    );

    // The wording itself still comes from the Arabic localizations.
    expect(
      localizations.formatMonthYear(DateTime(2006, 12, 7)),
      inner.formatMonthYear(DateTime(2006, 12, 7)).replaceAll('٢٠٠٦', '2006'),
    );
    expect(localizations.okButtonLabel, inner.okButtonLabel);
  });

  testWidgets('the date picker shows no Arabic-Indic digits', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();

    final String shown = tester
        .widgetList<Text>(find.byType(Text))
        .map((Text text) => text.data ?? '')
        .join(' | ');
    expect(
      _arabicIndic.hasMatch(shown),
      isFalse,
      reason: 'the picker should print Latin digits, saw: $shown',
    );
    expect(shown.contains('2006'), isTrue, reason: shown);
  });

  testWidgets('the English picker is unchanged', (WidgetTester tester) async {
    await tester.pumpWidget(_app(locale: const Locale('en')));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();

    final String shown = tester
        .widgetList<Text>(find.byType(Text))
        .map((Text text) => text.data ?? '')
        .join(' | ');
    expect(shown.contains('December 2006'), isTrue, reason: shown);
  });
}
