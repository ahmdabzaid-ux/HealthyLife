import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/app/latin_digits_localizations.dart';

/// The Arabic localizations wrapped so dates and numbers stay in Latin digits.
///
/// Every member forwards to the real localizations, so the test walks the ones
/// the app actually shows (dates, times, the picker header and the button
/// labels) and checks they come back as text, with no Arabic-Indic digits.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const List<String> arabicIndic = <String>[
    '٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩',
  ];

  bool hasArabicDigits(String value) =>
      arabicIndic.any((String digit) => value.contains(digit));

  late MaterialLocalizations inner;
  late LatinDigitsMaterialLocalizations wrapped;

  setUpAll(() async {
    inner = await GlobalMaterialLocalizations.delegate.load(
      const Locale('ar'),
    );
    wrapped = LatinDigitsMaterialLocalizations(inner);
  });

  final DateTime sample = DateTime(2006, 12, 7, 15, 4);

  test('dates and times are written in Latin digits', () {
    final Map<String, String> values = <String, String>{
      'decimal': wrapped.formatDecimal(1234),
      'hour': wrapped.formatHour(const TimeOfDay(hour: 15, minute: 4)),
      'minute': wrapped.formatMinute(const TimeOfDay(hour: 15, minute: 4)),
      'timeOfDay': wrapped.formatTimeOfDay(const TimeOfDay(hour: 15, minute: 4)),
      'year': wrapped.formatYear(sample),
      'compactDate': wrapped.formatCompactDate(sample),
      'shortDate': wrapped.formatShortDate(sample),
      'mediumDate': wrapped.formatMediumDate(sample),
      'fullDate': wrapped.formatFullDate(sample),
      'monthYear': wrapped.formatMonthYear(sample),
      'shortMonthDay': wrapped.formatShortMonthDay(sample),
      'decimalTwo': wrapped.formatDecimal(7),
    };

    for (final MapEntry<String, String> entry in values.entries) {
      expect(entry.value.trim(), isNotEmpty, reason: entry.key);
      expect(hasArabicDigits(entry.value), isFalse, reason: entry.key);
    }
  });

  test('the picker header and the year list keep their shape', () {
    expect(wrapped.formatYear(sample), contains('2006'));
    expect(wrapped.formatDecimal(2006).replaceAll(',', ''), '2006');
  });

  test('the text labels are forwarded', () {
    final Map<String, String> labels = <String, String>{
      'okButtonLabel': wrapped.okButtonLabel,
      'cancelButtonLabel': wrapped.cancelButtonLabel,
      'closeButtonLabel': wrapped.closeButtonLabel,
      'continueButtonLabel': wrapped.continueButtonLabel,
      'copyButtonLabel': wrapped.copyButtonLabel,
      'cutButtonLabel': wrapped.cutButtonLabel,
      'pasteButtonLabel': wrapped.pasteButtonLabel,
      'selectAllButtonLabel': wrapped.selectAllButtonLabel,
      'viewLicensesButtonLabel': wrapped.viewLicensesButtonLabel,
      'licensesPageTitle': wrapped.licensesPageTitle,
      'showMenuTooltip': wrapped.showMenuTooltip,
      'backButtonTooltip': wrapped.backButtonTooltip,
      'closeButtonTooltip': wrapped.closeButtonTooltip,
      'nextMonthTooltip': wrapped.nextMonthTooltip,
      'previousMonthTooltip': wrapped.previousMonthTooltip,
      'nextPageTooltip': wrapped.nextPageTooltip,
      'previousPageTooltip': wrapped.previousPageTooltip,
      'rowsPerPageTitle': wrapped.rowsPerPageTitle,
      'pasteButtonLabel2': wrapped.pasteButtonLabel,
    };

    for (final MapEntry<String, String> entry in labels.entries) {
      expect(entry.value.trim(), isNotEmpty, reason: entry.key);
    }
  });

  test('the methods with arguments are forwarded', () {
    expect(
      wrapped.aboutListTileTitle('HealthyLife'),
      isA<String>().having((String v) => v.trim(), 'text', isNotEmpty),
    );
    expect(
      wrapped.tabLabel(tabIndex: 1, tabCount: 3),
      isA<String>().having((String v) => v.trim(), 'text', isNotEmpty),
    );
    expect(
      wrapped.selectedRowCountTitle(2),
      isA<String>().having((String v) => v.trim(), 'text', isNotEmpty),
    );
    expect(
      wrapped.pageRowsInfoTitle(1, 10, 30, false),
      isA<String>().having((String v) => v.trim(), 'text', isNotEmpty),
    );
    expect(
      wrapped.licensesPackageDetailText(2),
      isA<String>().having((String v) => v.trim(), 'text', isNotEmpty),
    );
    expect(
      wrapped.formatTimeOfDay(
        const TimeOfDay(hour: 9, minute: 5),
        alwaysUse24HourFormat: true,
      ),
      isA<String>().having((String v) => hasArabicDigits(v), 'digits', isFalse),
    );
  });

  test('the month and day names come from the wrapped localizations', () {
    expect(wrapped.formatMonthYear(sample), contains('2006'));
    expect(
      wrapped.narrowWeekdays.length,
      inner.narrowWeekdays.length,
    );
    expect(
      wrapped.firstDayOfWeekIndex,
      inner.firstDayOfWeekIndex,
    );
  });

}
