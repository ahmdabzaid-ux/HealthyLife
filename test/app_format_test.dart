import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:healthylife/app/latin_digits_localizations.dart';
import 'package:healthylife/screens/common/app_format.dart';

final RegExp _arabicIndic = RegExp('[٠-٩۰-۹]');

late BuildContext _ctx;

Widget _app(String code) => MaterialApp(
  key: ValueKey<String>(code),
  locale: Locale(code),
  localizationsDelegates: const <LocalizationsDelegate<Object>>[
    LatinDigitsMaterialLocalizationsDelegate(),
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
  home: Builder(
    builder: (BuildContext context) {
      _ctx = context;
      return const SizedBox.shrink();
    },
  ),
);

/// Runs [body] against a freshly built app in [code]'s language.
///
/// A context only stays valid while its tree is mounted, so each language gets
/// its own pump and its assertions run before the next one replaces it.
Future<void> _withLocale(
  WidgetTester tester,
  String code,
  void Function(BuildContext context) body,
) async {
  await tester.pumpWidget(_app(code));
  await tester.pumpAndSettle();
  body(_ctx);
}

void main() {
  group('appNumber', () {
    test('groups thousands and leaves small numbers alone', () {
      expect(appNumber(0), '0');
      expect(appNumber(7), '7');
      expect(appNumber(999), '999');
      expect(appNumber(1000), '1,000');
      expect(appNumber(1850), '1,850');
      expect(appNumber(1234567890123), '1,234,567,890,123');
    });

    test('keeps the sign outside the grouping', () {
      expect(appNumber(-1850), '-1,850');
      expect(appNumber(-5), '-5');
    });

    test('a missing value reads as a dash', () {
      expect(appNumber(null), '—');
    });

    test('decimals are kept, trailing zeros are dropped', () {
      expect(appNumber(1850.5, decimals: 1), '1,850.5');
      expect(appNumber(1234.5, decimals: 2), '1,234.5');
      expect(appNumber(2.25, decimals: 1), '2.3');
      expect(appNumber(1.05, decimals: 2), '1.05');
      expect(appNumber(0.5, decimals: 1), '0.5');
    });

    test('a whole number written with decimals still shows no dot', () {
      expect(appNumber(1850, decimals: 1), '1,850');
      expect(appNumber(1850.0, decimals: 2), '1,850');
      expect(appNumber(0, decimals: 2), '0');
    });

    test('rounds to the requested number of decimals', () {
      expect(appNumber(2.6, decimals: 0), '3');
      expect(appNumber(1.4, decimals: 0), '1');
    });
  });

  group('appFieldNumber', () {
    test('never groups, because the field parses it back', () {
      expect(appFieldNumber(2000), '2000');
      expect(appFieldNumber(1234567), '1234567');
      expect(appParseNumber(appFieldNumber(1234567)), 1234567);
    });

    test('a missing value is an empty field', () {
      expect(appFieldNumber(null), '');
    });

    test('drops trailing zeros and a dangling dot', () {
      expect(appFieldNumber(2.5, decimals: 1), '2.5');
      expect(appFieldNumber(2, decimals: 1), '2');
      expect(appFieldNumber(-3.25, decimals: 2), '-3.25');
      expect(appFieldNumber(0.5, decimals: 2), '0.5');
    });
  });

  group('appLatinDigits', () {
    test('rewrites Arabic-Indic and Persian digits', () {
      expect(appLatinDigits('١٢٣'), '123');
      expect(appLatinDigits('۰۱۲۳۴۵۶۷۸۹'), '0123456789');
      expect(appLatinDigits('١2٣'), '123');
    });

    test('rewrites the Arabic decimal separator', () {
      expect(appLatinDigits('٢٫٥'), '2.5');
    });

    test('leaves other text alone', () {
      expect(appLatinDigits('2.5 kg'), '2.5 kg');
      expect(appLatinDigits(''), '');
      expect(appLatinDigits('ماء'), 'ماء');
    });
  });

  group('appParseNumber', () {
    test('reads both digit sets', () {
      expect(appParseNumber('2.5'), 2.5);
      expect(appParseNumber('٢٫٥'), 2.5);
      expect(appParseNumber('١٢٣'), 123);
    });

    test('ignores surrounding spaces', () {
      expect(appParseNumber(' 42 '), 42);
    });

    test('a short comma is a decimal point, a full group is thousands', () {
      // Reading every comma as a decimal point was a bug: it turned "2,000"
      // into 2.0. A comma followed by exactly three digits is a thousands
      // separator now, and anything that could be read both ways is refused.
      expect(appParseNumber('2,5'), 2.5);
      expect(appParseNumber('2,000'), 2000);
      expect(appParseNumber('1.234,5'), isNull);
    });

    test('anything else is null', () {
      expect(appParseNumber(null), isNull);
      expect(appParseNumber(''), isNull);
      expect(appParseNumber('abc'), isNull);
      expect(appParseNumber('1.2.3'), isNull);
    });
  });

  group('appParseInt', () {
    test('reads both digit sets', () {
      expect(appParseInt('42'), 42);
      expect(appParseInt('٤٢'), 42);
      expect(appParseInt(' 7 '), 7);
    });

    test('refuses what is not a whole number', () {
      expect(appParseInt(null), isNull);
      expect(appParseInt(''), isNull);
      expect(appParseInt('4.5'), isNull);
      expect(appParseInt('2,5'), isNull);
      expect(appParseInt('abc'), isNull);
      // "2,000" used to come back as null because of the same comma bug.
      expect(appParseInt('2,000'), 2000);
    });
  });

  test('appLtr wraps a value in isolate marks', () {
    expect(appLtr('500 ml'), '\u2066500 ml\u2069');
    expect(appLtr('500 ml').codeUnitAt(0), 0x2066);
    expect(appLtr('500 ml').codeUnitAt(appLtr('500 ml').length - 1), 0x2069);
  });

  testWidgets('the app is Arabic only when the locale says so', (
    WidgetTester tester,
  ) async {
    await _withLocale(tester, 'ar', (BuildContext ar) {
      expect(appIsArabic(ar), isTrue);
      expect(appText(ar, 'Water', 'الماء'), 'الماء');
    });

    await _withLocale(tester, 'en', (BuildContext en) {
      expect(appIsArabic(en), isFalse);
      expect(appText(en, 'Water', 'الماء'), 'Water');
    });
  });

  testWidgets('every month has a name in both languages', (
    WidgetTester tester,
  ) async {
    await _withLocale(tester, 'ar', (BuildContext ar) {
      final Set<String> arabic = <String>{};
      for (int month = 1; month <= 12; month++) {
        final String name = appMonthName(ar, month);
        expect(name.trim(), isNotEmpty, reason: 'month $month');
        expect(_arabicIndic.hasMatch(name), isFalse, reason: name);
        arabic.add(name);
      }
      expect(arabic.length, 12);
      expect(appMonthName(ar, 1), 'يناير');
      expect(appMonthName(ar, 12), 'ديسمبر');
    });

    await _withLocale(tester, 'en', (BuildContext en) {
      final Set<String> english = <String>{};
      for (int month = 1; month <= 12; month++) {
        final String name = appMonthName(en, month);
        expect(name.trim(), isNotEmpty, reason: 'month $month');
        english.add(name);
      }
      expect(english.length, 12);
      expect(appMonthName(en, 1), 'Jan');
      expect(appMonthName(en, 12), 'Dec');
    });
  });

  testWidgets('dates read the same way on every screen', (
    WidgetTester tester,
  ) async {
    final DateTime date = DateTime(2026, 12, 6);

    await _withLocale(tester, 'en', (BuildContext en) {
      expect(appFormatDate(en, date), 'Dec 6, 2026');
      expect(appFormatDateWithWeekday(en, date), 'Sunday, Dec 6, 2026');
    });

    await _withLocale(tester, 'ar', (BuildContext ar) {
      expect(appFormatDate(ar, date), '6 ديسمبر 2026');
      expect(appFormatDateWithWeekday(ar, date), 'الأحد، 6 ديسمبر 2026');
      expect(_arabicIndic.hasMatch(appFormatDate(ar, date)), isFalse);
    });
  });

  testWidgets('a one-digit day keeps no padding in the long form', (
    WidgetTester tester,
  ) async {
    final DateTime date = DateTime(2026, 1, 9);
    await _withLocale(tester, 'en', (BuildContext en) {
      expect(appFormatDate(en, date), 'Jan 9, 2026');
      expect(appFormatDateWithWeekday(en, date), 'Friday, Jan 9, 2026');
    });

    await _withLocale(tester, 'ar', (BuildContext ar) {
      expect(appFormatDate(ar, date), '9 يناير 2026');
    });
  });

  test('the day-first field form is always padded', () {
    expect(appFormatDateDmy(DateTime(2026, 12, 6)), '06/12/2026');
    expect(appFormatDateDmy(DateTime(2026, 1, 9)), '09/01/2026');
    expect(appFormatDateDmy(DateTime(2006, 1, 1)), '01/01/2006');
  });

  testWidgets('the time keeps its digits in order inside Arabic text', (
    WidgetTester tester,
  ) async {
    final DateTime sevenThirty = DateTime(2026, 12, 6, 19, 30);

    await _withLocale(tester, 'en', (BuildContext en) {
      expect(appTimeText(en, sevenThirty), '\u20667:30 PM\u2069');
    });

    await _withLocale(tester, 'ar', (BuildContext ar) {
      final String arabic = appTimeText(ar, sevenThirty);
      expect(arabic.startsWith('\u2066'), isTrue, reason: arabic);
      expect(arabic.endsWith('\u2069'), isTrue, reason: arabic);
      expect(arabic.contains('7:30'), isTrue, reason: arabic);
      expect(_arabicIndic.hasMatch(arabic), isFalse, reason: arabic);
    });
  });

  testWidgets('the shared error labels are translated', (
    WidgetTester tester,
  ) async {
    await _withLocale(tester, 'en', (BuildContext en) {
      expect(appRetryLabel(en), 'Try again');
      expect(appLoadFailedLabel(en), 'Could not load this data');
    });

    await _withLocale(tester, 'ar', (BuildContext ar) {
      expect(appRetryLabel(ar), 'حاول مرة أخرى');
      expect(appLoadFailedLabel(ar), 'تعذر تحميل البيانات');
    });
  });
}
