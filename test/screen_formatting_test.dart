import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:healthylife/app/app_strings.dart';
import 'package:healthylife/app/latin_digits_localizations.dart';
import 'package:healthylife/models/nutrition_models.dart';
import 'package:healthylife/models/sleep_record.dart';
import 'package:healthylife/screens/nutrition/nutrition_ui.dart';
import 'package:healthylife/screens/progress/progress_format.dart';
import 'package:healthylife/screens/sleep/sleep_ui.dart';
import 'package:healthylife/screens/water/water_ui.dart';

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

Future<void> _withLocale(
  WidgetTester tester,
  String code,
  void Function(BuildContext context) body,
) async {
  await tester.pumpWidget(_app(code));
  await tester.pumpAndSettle();
  body(_ctx);
}

NutritionLogEntry _entry({
  String id = 'e1',
  String foodName = 'Chicken',
  bool quick = false,
  String? photoPath,
}) => NutritionLogEntry(
  id: id,
  foodNameSnapshot: foodName,
  mealId: 'lunch',
  date: DateTime(2026, 12, 6),
  loggedAt: DateTime(2026, 12, 6, 13),
  servingLabelSnapshot: '100 g',
  servingGrams: 100,
  quantity: 1,
  nutrientsSnapshot: const NutritionValues(caloriesKcal: 165),
  isQuickCalories: quick,
  photoPath: photoPath,
);

const NutritionNoun _daysNoun = NutritionNoun(
  enOne: 'day',
  enMany: 'days',
  arZero: 'لا أيام',
  arOne: 'يوم واحد',
  arTwo: 'يومان',
  arFew: 'أيام',
  arMany: 'يومًا',
);

void main() {
  group('nutrition wording', () {
    testWidgets('a count reads the same in both languages', (
      WidgetTester tester,
    ) async {
      await _withLocale(tester, 'en', (BuildContext context) {
        expect(nutritionCountText(context, 0, _daysNoun), '0 days');
        expect(nutritionCountText(context, 1, _daysNoun), '1 day');
        expect(nutritionCountText(context, 2, _daysNoun), '2 days');
        expect(nutritionCountText(context, 11, _daysNoun), '11 days');
      });

      await _withLocale(tester, 'ar', (BuildContext context) {
        expect(nutritionCountText(context, 0, _daysNoun), 'لا أيام');
        expect(nutritionCountText(context, 1, _daysNoun), 'يوم واحد');
        expect(nutritionCountText(context, 2, _daysNoun), 'يومان');
        expect(nutritionCountText(context, 3, _daysNoun), '3 أيام');
        expect(nutritionCountText(context, 10, _daysNoun), '10 أيام');
        expect(nutritionCountText(context, 11, _daysNoun), '11 يومًا');
        expect(nutritionCountText(context, 100, _daysNoun), '100 يومًا');
      });
    });

    testWidgets('units are translated but the digits stay Latin', (
      WidgetTester tester,
    ) async {
      await _withLocale(tester, 'en', (BuildContext context) {
        expect(nutritionUnit(context, 'kcal'), 'kcal');
        expect(nutritionUnit(context, 'g'), 'g');
        expect(nutritionAmount(context, 165, 'kcal'), '165 kcal');
        expect(nutritionAmount(context, null, 'g'), '— g');
      });

      await _withLocale(tester, 'ar', (BuildContext context) {
        expect(nutritionUnit(context, 'kcal'), 'سعرة');
        expect(nutritionUnit(context, 'g'), 'جم');
        expect(nutritionUnit(context, 'mg'), 'مجم');
        expect(nutritionUnit(context, 'kg'), 'kg');
        expect(nutritionAmount(context, 1650, 'kcal'), '1,650 سعرة');
        expect(nutritionAmount(context, 2.25, 'g', decimals: 1), '2.3 جم');
      });
    });

    testWidgets('the weekday letter follows the day', (
      WidgetTester tester,
    ) async {
      // 2026-12-07 is a Monday.
      final List<DateTime> week = <DateTime>[
        for (int day = 7; day <= 13; day++) DateTime(2026, 12, day),
      ];

      await _withLocale(tester, 'en', (BuildContext context) {
        expect(
          week.map((DateTime d) => nutritionWeekdayLetter(context, d)).join(),
          'MTWTFSS',
        );
      });

      await _withLocale(tester, 'ar', (BuildContext context) {
        expect(
          week.map((DateTime d) => nutritionWeekdayLetter(context, d)).join(),
          'نثرخجسح',
        );
      });
    });

    testWidgets('a quantity and a serving read in the right order', (
      WidgetTester tester,
    ) async {
      await _withLocale(tester, 'en', (BuildContext context) {
        expect(
          nutritionServingWithQuantity(context, '100 g', '1.5'),
          '100 g × 1.5',
        );
        expect(nutritionFraction(context, 2, 7), '2 / 7');
        expect(nutritionRatio(context, 2, 7), '2/7');
        expect(nutritionLtr(context, '2 L'), '2 L');
      });

      await _withLocale(tester, 'ar', (BuildContext context) {
        expect(
          nutritionServingWithQuantity(context, '100 جم', '1.5'),
          '1.5 × 100 جم',
        );
        expect(nutritionFraction(context, 2, 7), '\u20662 / 7\u2069');
        expect(nutritionRatio(context, 2, 7), '\u20662/7\u2069');
        expect(nutritionLtr(context, '2 لتر'), '\u20662 لتر\u2069');
      });
    });

    testWidgets('a fraction with nothing logged still reads', (
      WidgetTester tester,
    ) async {
      await _withLocale(tester, 'en', (BuildContext context) {
        expect(nutritionFraction(context, 0, 7), '0 / 7');
        expect(nutritionRatio(context, 0, 0), '0/0');
      });
    });

    testWidgets('the missing-calories line has an Arabic form per count', (
      WidgetTester tester,
    ) async {
      await _withLocale(tester, 'en', (BuildContext context) {
        expect(
          nutritionMissingCaloriesLine(context, 1),
          '1 entry has unknown calories',
        );
        expect(
          nutritionMissingCaloriesLine(context, 3),
          '3 entries have unknown calories',
        );
      });

      await _withLocale(tester, 'ar', (BuildContext context) {
        expect(nutritionMissingCaloriesLine(context, 1), 'سجل واحد سعراته غير معروفة');
        expect(nutritionMissingCaloriesLine(context, 2), 'سجلان سعراتهما غير معروفة');
        expect(nutritionMissingCaloriesLine(context, 3), '3 سجلات سعراتها غير معروفة');
        expect(nutritionMissingCaloriesLine(context, 11), '11 سجلًا سعراتها غير معروفة');
      });
    });

    testWidgets('a stored serving label is shown in the app language', (
      WidgetTester tester,
    ) async {
      await _withLocale(tester, 'en', (BuildContext context) {
        expect(nutritionServingLabel(context, '100 g'), '100 g');
        expect(nutritionServingLabel(context, '1 entry'), '1 entry');
      });

      await _withLocale(tester, 'ar', (BuildContext context) {
        expect(nutritionServingLabel(context, '1 entry'), 'حصة واحدة');
        expect(nutritionServingLabel(context, '100 g'), '100 جم');
        expect(nutritionServingLabel(context, '250 g'), '250 جم');
        expect(nutritionServingLabel(context, '1 glass'), '1 glass');
      });
    });

    testWidgets('an entry keeps its own name unless the food has one', (
      WidgetTester tester,
    ) async {
      await _withLocale(tester, 'en', (BuildContext context) {
        expect(nutritionEntryTitle(context, _entry()), 'Chicken');
        expect(
          nutritionEntryTitle(context, _entry(foodName: 'Stored'), foodName: 'Live'),
          'Live',
        );
        expect(
          nutritionEntryTitle(context, _entry(foodName: 'Stored'), foodName: '  '),
          'Stored',
        );
        expect(
          nutritionEntryTitle(
            context,
            _entry(foodName: 'Photo meal', photoPath: '/tmp/a.jpg'),
          ),
          tr(context, 'mealPhoto'),
        );
        expect(
          nutritionEntryTitle(
            context,
            _entry(foodName: 'Quick Add Calories', quick: true),
          ),
          tr(context, 'quickAddCalories2'),
        );
        expect(
          nutritionEntryTitle(context, _entry(foodName: 'Quick Add Calories')),
          'Quick Add Calories',
          reason: 'a normal entry keeps the snapshot even with that name',
        );
      });
    });

    testWidgets('the food facts line shows the calories or a dash', (
      WidgetTester tester,
    ) async {
      const FoodItem known = FoodItem(
        id: 'f1',
        name: 'Chicken',
        nutrientsPer100g: NutritionValues(caloriesKcal: 165),
      );
      const FoodItem unknown = FoodItem(
        id: 'f2',
        name: 'Mystery',
        nutrientsPer100g: NutritionValues(),
      );

      await _withLocale(tester, 'en', (BuildContext context) {
        expect(nutritionFoodFactsLabel(context, known), '100 g · 165 kcal');
        expect(nutritionFoodFactsLabel(context, unknown), '100 g · kcal —');
      });

      await _withLocale(tester, 'ar', (BuildContext context) {
        expect(nutritionFoodFactsLabel(context, known), '100 جم · 165 سعرة');
      });
    });

    testWidgets('a meal id becomes its name, and anything else is a snack', (
      WidgetTester tester,
    ) async {
      await _withLocale(tester, 'en', (BuildContext context) {
        expect(nutritionFormatMeal('breakfast', context), tr(context, 'breakfast'));
        expect(nutritionFormatMeal('lunch', context), tr(context, 'lunch'));
        expect(nutritionFormatMeal('dinner', context), tr(context, 'dinner'));
        expect(nutritionFormatMeal('snacks', context), tr(context, 'snacks'));
        expect(nutritionFormatMeal('something-else', context), tr(context, 'snacks'));
      });
    });
  });

  group('water wording', () {
    testWidgets('amounts switch to litres from a thousand', (
      WidgetTester tester,
    ) async {
      await _withLocale(tester, 'en', (BuildContext context) {
        expect(waterAmountText(context, 250), '\u2066250 ml\u2069');
        expect(waterAmountText(context, 999), '\u2066999 ml\u2069');
        expect(waterAmountText(context, 1000), '\u20661 L\u2069');
        expect(waterAmountText(context, 1500), '\u20661.5 L\u2069');
        expect(waterLitersText(context, 500), '\u20660.5 L\u2069');
        expect(waterLitersText(context, 2000), '\u20662 L\u2069');
        expect(waterLitersText(context, 0), '\u20660 L\u2069');
      });

      await _withLocale(tester, 'ar', (BuildContext context) {
        expect(waterAmountText(context, 250), '\u2066250 مل\u2069');
        expect(waterAmountText(context, 1500), '\u20661.5 لتر\u2069');
        expect(waterLitersText(context, 2000), '\u20662 لتر\u2069');
      });
    });

    testWidgets('the progress caption falls back to a dash without a goal', (
      WidgetTester tester,
    ) async {
      await _withLocale(tester, 'en', (BuildContext context) {
        expect(waterProgressText(context, 1200, 2000), '\u20661.2 / 2 L\u2069');
        expect(waterProgressText(context, 500, null), '\u20660.5 / — L\u2069');
        expect(waterProgressText(context, 500, 0), '\u20660.5 / — L\u2069');
        expect(waterProgressText(context, 0, 2000), '\u20660 / 2 L\u2069');
      });
    });

    testWidgets('dates, months and times follow the app language', (
      WidgetTester tester,
    ) async {
      final DateTime date = DateTime(2026, 12, 6, 19, 30);

      await _withLocale(tester, 'en', (BuildContext context) {
        expect(waterDateText(context, date), 'Dec 6, 2026');
        expect(waterMonthText(context, date), 'Dec 2026');
        expect(waterTimeText(context, date), '\u20667:30 PM\u2069');
        expect(waterWeekdayLabels(context).first, 'Sun');
        expect(waterWeekdayLabels(context, singleLetter: true).first, 'S');
        expect(waterWeekdayLabels(context).length, 7);
      });

      await _withLocale(tester, 'ar', (BuildContext context) {
        expect(waterDateText(context, date), '6 ديسمبر 2026');
        expect(waterMonthText(context, date), 'ديسمبر 2026');
        expect(waterWeekdayLabels(context).first, 'أحد');
        expect(waterWeekdayLabels(context, singleLetter: true).first, 'ح');
        final String time = waterTimeText(context, date);
        expect(_arabicIndic.hasMatch(time), isFalse, reason: time);
        expect(time.contains('7:30'), isTrue, reason: time);
      });
    });
  });

  group('sleep wording', () {
    testWidgets('a duration reads as words in both languages', (
      WidgetTester tester,
    ) async {
      await _withLocale(tester, 'en', (BuildContext context) {
        expect(sleepLocalizedDuration(context, 450), '7h 30m');
        expect(sleepLocalizedDuration(context, 480), '8h');
        expect(sleepLocalizedDuration(context, 45), '45m');
        expect(sleepLocalizedDuration(context, 0), '0m');
        expect(sleepLocalizedDuration(context, -5), '0m');
        expect(sleepLocalizedDurationShort(context, 450), '7h 30m');
      });

      await _withLocale(tester, 'ar', (BuildContext context) {
        expect(sleepLocalizedDuration(context, 450), '7 ساعات و30 دقيقة');
        expect(sleepLocalizedDuration(context, 480), '8 ساعات');
        expect(sleepLocalizedDuration(context, 45), '45 دقيقة');
        expect(sleepLocalizedDuration(context, 60), 'ساعة واحدة');
        expect(sleepLocalizedDuration(context, 120), 'ساعتان');
        expect(sleepLocalizedDuration(context, 11 * 60), '11 ساعة');
        expect(sleepLocalizedDuration(context, 1), 'دقيقة واحدة');
        expect(sleepLocalizedDuration(context, 2), 'دقيقتان');
        expect(sleepLocalizedDuration(context, 5), '5 دقائق');
        expect(sleepLocalizedDuration(context, 11), '11 دقيقة');
        expect(sleepLocalizedDuration(context, 0), '0 دقيقة');
        expect(sleepLocalizedDurationShort(context, 450), '7 س 30 د');
        expect(sleepLocalizedDurationShort(context, 480), '8 س');
        expect(sleepLocalizedDurationShort(context, 45), '45 د');
        expect(sleepLocalizedDurationShort(context, 0), '0 د');
      });
    });

    testWidgets('the record count has an Arabic form per count', (
      WidgetTester tester,
    ) async {
      await _withLocale(tester, 'en', (BuildContext context) {
        expect(sleepLocalizedRecordCount(context, 0), '0 saved records');
        expect(sleepLocalizedRecordCount(context, 1), '1 saved record');
        expect(sleepLocalizedRecordCount(context, 3), '3 saved records');
      });

      await _withLocale(tester, 'ar', (BuildContext context) {
        expect(sleepLocalizedRecordCount(context, 0), 'لا توجد سجلات محفوظة');
        expect(sleepLocalizedRecordCount(context, 1), 'سجل واحد محفوظ');
        expect(sleepLocalizedRecordCount(context, 2), 'سجلان محفوظان');
        expect(sleepLocalizedRecordCount(context, 5), '5 سجلات محفوظة');
        expect(sleepLocalizedRecordCount(context, 11), '11 سجلًا محفوظًا');
      });
    });

    testWidgets('dates, times and qualities are translated', (
      WidgetTester tester,
    ) async {
      final DateTime date = DateTime(2026, 12, 6, 7, 5);

      await _withLocale(tester, 'en', (BuildContext context) {
        expect(sleepLocalizedDate(context, date), 'Dec 6, 2026');
        expect(sleepQualityText(context, SleepQuality.excellent), tr(context, 'excellent'));
        expect(sleepQualityText(context, SleepQuality.poor), tr(context, 'poor'));
      });

      await _withLocale(tester, 'ar', (BuildContext context) {
        expect(sleepLocalizedDate(context, date), '6 ديسمبر 2026');
        expect(sleepQualityText(context, SleepQuality.fair), tr(context, 'fair'));
        final String time = sleepLocalizedTime(context, date);
        expect(_arabicIndic.hasMatch(time), isFalse, reason: time);
        expect(time.contains('7:05'), isTrue, reason: time);
      });
    });

    test('a note decides its own direction', () {
      expect(sleepNotesDirection('slept well'), TextDirection.ltr);
      expect(sleepNotesDirection('نوم هادئ'), TextDirection.rtl);
      expect(sleepNotesDirection('12345'), isNull);
      expect(sleepNotesDirection(''), isNull);
      expect(sleepNotesDirection('ok نوم'), TextDirection.ltr);
      expect(sleepNotesDirection('نوم ok'), TextDirection.rtl);
    });
  });

  group('progress wording', () {
    test('counts use the Arabic form that matches the number', () {
      expect(progressDaysLabel(1, isArabic: false), 'day');
      expect(progressDaysLabel(2, isArabic: false), 'days');
      expect(progressDaysLabel(0, isArabic: false), 'days');

      expect(progressDaysLabel(1, isArabic: true), 'يوم');
      expect(progressDaysLabel(2, isArabic: true), 'يومين');
      expect(progressDaysLabel(3, isArabic: true), 'أيام');
      expect(progressDaysLabel(10, isArabic: true), 'أيام');
      expect(progressDaysLabel(11, isArabic: true), 'يوم');
      expect(progressDaysLabel(0, isArabic: true), 'يوم');

      expect(progressSessionsLabel(2, isArabic: true), 'جلستين');
      expect(progressSessionsLabel(4, isArabic: true), 'جلسات');
      expect(progressNightsLabel(2, isArabic: true), 'ليلتين');
      expect(progressNightsLabel(7, isArabic: true), 'ليالي');
      expect(progressNightsLabel(1, isArabic: false), 'night');
    });

    test('a count label takes its own words', () {
      expect(
        progressCountLabel(
          2,
          isArabic: true,
          enOne: 'rep',
          enMany: 'reps',
          arOne: 'تكرار',
          arTwo: 'تكرارين',
          arFew: 'تكرارات',
          arMany: 'تكرار',
        ),
        'تكرارين',
      );
    });

    test('a duration reads as a clock time', () {
      expect(progressClockDuration(425), '7:05');
      expect(progressClockDuration(0), '0:00');
      expect(progressClockDuration(5), '0:05');
      expect(progressClockDuration(1440), '24:00');
      expect(progressClockDuration(-30), '0:00');
    });

    test('thousands are grouped and the sign stays outside', () {
      expect(progressThousands(0), '0');
      expect(progressThousands(999), '999');
      expect(progressThousands(1980), '1,980');
      expect(progressThousands(1234567), '1,234,567');
      expect(progressThousands(-1980), '-1,980');
      expect(progressThousands(1980.4), '1,980');
    });
  });
}
