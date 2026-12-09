import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:healthylife/app/app_strings.dart';
import 'package:healthylife/screens/common/app_format.dart';
import 'package:healthylife/screens/common/unit_text.dart';
import 'package:healthylife/services/settings/unit_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  group('appParseNumber', () {
    test('keeps plain numbers exactly as they were', () {
      expect(appParseNumber('70'), 70);
      expect(appParseNumber('70.5'), 70.5);
      expect(appParseNumber(' 86.4 '), 86.4);
      expect(appParseNumber('٠'), 0);
    });

    test('reads a short comma as a decimal separator', () {
      expect(appParseNumber('1,5'), 1.5);
      expect(appParseNumber('70,25'), 70.25);
      expect(appParseNumber('١,٥'), 1.5);
    });

    test('reads a three digit group after the comma as thousands', () {
      expect(appParseNumber('2,000'), 2000);
      expect(appParseNumber('1,234,567'), 1234567);
    });

    test('refuses input it cannot read with confidence', () {
      expect(appParseNumber('1.234,5'), isNull);
      expect(appParseNumber('1,23,456'), isNull);
      expect(appParseNumber('1,2345'), isNull);
      expect(appParseNumber('1,'), isNull);
      expect(appParseNumber(',5'), isNull);
      expect(appParseNumber(''), isNull);
      expect(appParseNumber(null), isNull);
    });

    test('appParseInt only accepts whole numbers', () {
      expect(appParseInt('7'), 7);
      expect(appParseInt('2,000'), 2000);
      expect(appParseInt('7,5'), isNull);
      expect(appParseInt('abc'), isNull);
    });
  });

  group('units', () {
    tearDown(() => UnitPreferences.current = UnitPreferences.defaults);

    test('metric prints the numbers the app shipped with', () {
      UnitPreferences.current = const UnitPreferences(metric: true);
      expect(appWeightValue(70), '70.0');
      expect(appWeightSignedValue(-0.8), '−0.8');
      expect(appWeightUnitKey, 'kg');
      expect(appHeightUnitKey, 'cm');
      expect(
        appWeightSentenceKey('weightInKg', 'weightInLb'),
        'weightInKg',
      );
    });

    test('imperial converts the weight and names the pound', () {
      UnitPreferences.current = const UnitPreferences(metric: false);
      expect(appWeightValue(70), '154.3');
      expect(appWeightValue(100), '220.5');
      expect(appWeightSignedValue(-0.8), '−1.8');
      expect(appWeightUnitKey, 'lb');
      expect(appHeightUnitKey, 'in');
      expect(
        appWeightSentenceKey('weightInKg', 'weightInLb'),
        'weightInLb',
      );
    });

    test('a typed weight comes back as kilograms', () {
      UnitPreferences.current = const UnitPreferences(metric: false);
      expect(appWeightFromInput('154.3'), closeTo(69.99, 0.01));
      UnitPreferences.current = const UnitPreferences(metric: true);
      expect(appWeightFromInput('70,5'), 70.5);
    });

    test('setMetric keeps the current setting in step', () async {
      await UnitPreferences.setMetric(false);
      expect(UnitPreferences.current.metric, isFalse);
      await UnitPreferences.load();
      expect(UnitPreferences.current.metric, isFalse);
      await UnitPreferences.setMetric(true);
      expect(UnitPreferences.current.metric, isTrue);
    });
  });

  group('sleep clock times', () {
    testWidgets('are wrapped so they keep their order in Arabic', (
      WidgetTester tester,
    ) async {
      late String text;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (BuildContext context) {
              text = appClockText(
                context,
                const TimeOfDay(hour: 7, minute: 5),
              );
              return const SizedBox();
            },
          ),
        ),
      );
      expect(text.startsWith('\u2066'), isTrue);
      expect(text.endsWith('\u2069'), isTrue);
    });
  });

  group('water tooltips', () {
    test('use Latin digits like the rest of the app', () {
      const List<String> keys = <String>['decreaseBy250Ml', 'increaseBy250Ml'];
      for (final String key in keys) {
        final String arabic = trPlain(key, isArabic: true);
        expect(arabic.contains('250'), isTrue, reason: key);
        expect(RegExp('[٠-٩]').hasMatch(arabic), isFalse, reason: key);
      }
    });
  });
}
