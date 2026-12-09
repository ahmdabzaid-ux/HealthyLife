import 'package:flutter/material.dart';

/// Number, date and unit formatting shared by every screen.
///
/// Each module used to carry its own copy of the month names and its own way of
/// writing a number, so the same value read differently depending on which
/// screen showed it. Everything now goes through here.

bool appIsArabic(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ar';

/// Picks the Arabic string when the app is in Arabic, the English one otherwise.
String appText(BuildContext context, String en, String ar) =>
    appIsArabic(context) ? ar : en;

/// Wraps a number and its unit so right-to-left text keeps the digits in order.
///
/// Without the isolate markers an Arabic paragraph reorders "2 L per day" to
/// "L per day 2" and "500 ml" to "ml 500". U+2066 (LRI) ... U+2069 (PDI)
/// keeps the run left-to-right inside the surrounding RTL text.
String appLtr(String value) => '\u2066$value\u2069';

/// "1,850" / "1,850.5" — thousands separated the same way on every screen.
String appNumber(num? value, {int decimals = 0}) {
  if (value == null) return '—';
  final String fixed = value.toStringAsFixed(decimals);
  String whole = fixed;
  String fraction = '';
  if (decimals > 0 && fixed.contains('.')) {
    whole = fixed.substring(0, fixed.indexOf('.'));
    fraction = fixed
        .substring(fixed.indexOf('.') + 1)
        .replaceFirst(RegExp(r'0+$'), '');
  }
  final String grouped = whole.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (match) => ',',
  );
  return fraction.isEmpty ? grouped : '$grouped.$fraction';
}

/// A number written into an editable field: never grouped, because the field
/// is read back with a plain number parser and "2,000" would not parse.
String appFieldNumber(num? value, {int decimals = 0}) {
  if (value == null) return '';
  final String fixed = value.toStringAsFixed(decimals);
  if (!fixed.contains('.')) return fixed;
  return fixed
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}

const List<String> _appMonthsEn = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const List<String> _appMonthsAr = <String>[
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

const List<String> _appWeekdaysEn = <String>[
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const List<String> _appWeekdaysAr = <String>[
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

String appMonthName(BuildContext context, int month) =>
    (appIsArabic(context) ? _appMonthsAr : _appMonthsEn)[month - 1];

/// "Dec 6, 2026" / "6 ديسمبر 2026" — the app's single date format.
String appFormatDate(BuildContext context, DateTime date) {
  if (appIsArabic(context)) {
    return '${date.day} ${_appMonthsAr[date.month - 1]} ${date.year}';
  }
  return '${_appMonthsEn[date.month - 1]} ${date.day}, ${date.year}';
}

/// "06/12/2026" — the day-first form the date-of-birth fields show.
String appFormatDateDmy(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';

/// "Monday, Dec 6, 2026" / "الاثنين، 6 ديسمبر 2026".
String appFormatDateWithWeekday(BuildContext context, DateTime date) {
  if (appIsArabic(context)) {
    return '${_appWeekdaysAr[date.weekday - 1]}، ${appFormatDate(context, date)}';
  }
  return '${_appWeekdaysEn[date.weekday - 1]}, ${appFormatDate(context, date)}';
}

/// "7:30 PM" / "7:30 م" — the app's single time format.
String appTimeText(BuildContext context, DateTime value) =>
    appClockText(context, TimeOfDay.fromDateTime(value));

/// The same format for a bare [TimeOfDay], still wrapped for right-to-left
/// text so the time keeps its "7:30" order inside an Arabic sentence.
String appClockText(BuildContext context, TimeOfDay value) =>
    appLtr(value.format(context));

/// Rewrites Arabic-Indic digits (٠-٩, ۰-۹) and the Arabic decimal separator
/// as plain Latin digits, so a number typed on an Arabic keyboard parses.
String appLatinDigits(String input) {
  final StringBuffer buffer = StringBuffer();
  for (final int rune in input.runes) {
    if (rune >= 0x0660 && rune <= 0x0669) {
      buffer.writeCharCode(0x30 + rune - 0x0660);
    } else if (rune >= 0x06F0 && rune <= 0x06F9) {
      buffer.writeCharCode(0x30 + rune - 0x06F0);
    } else if (rune == 0x066B) {
      buffer.write('.');
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}

/// Reads a number the user typed in either digit set.
///
/// A comma is read as a thousands separator when exactly three digits follow
/// it ("2,000" is two thousand), and as a decimal separator otherwise
/// ("1,5" is one and a half). Input that could be read both ways, such as
/// "1.234,5" or "1,23,456", is refused rather than guessed at.
double? appParseNumber(String? input) {
  if (input == null) return null;
  final String text = appLatinDigits(input).trim();
  if (text.isEmpty) return null;

  final int commas = ','.allMatches(text).length;
  final int dots = '.'.allMatches(text).length;
  if (commas == 0 && dots == 0) return double.tryParse(text);
  // Both separators in one number, or the same one twice, cannot be told
  // apart with confidence.
  if (commas > 0 && dots > 0) return null;

  if (dots == 1) {
    final List<String> parts = text.split('.');
    if (parts.length != 2 || parts[0].isEmpty || parts[1].isEmpty) return null;
    if (!_appDigits.hasMatch(parts[0]) || !_appDigits.hasMatch(parts[1])) {
      return null;
    }
    return double.tryParse(text);
  }

  final List<String> parts = text.split(',');
  if (parts.first.isEmpty || !_appDigits.hasMatch(parts.first)) return null;
  for (final String part in parts.skip(1)) {
    if (!_appDigits.hasMatch(part)) return null;
  }
  if (parts.length > 2) {
    // "1,234,567": every group after the first is exactly three digits.
    for (final String part in parts.skip(1)) {
      if (part.length != 3) return null;
    }
    return double.tryParse(parts.join());
  }
  final String fraction = parts[1];
  if (fraction.length == 3) {
    // "2,000" is two thousand, not two.
    return double.tryParse(parts.join());
  }
  if (fraction.length > 3) return null;
  return double.tryParse('${parts[0]}.$fraction');
}

final RegExp _appDigits = RegExp(r'^[0-9]+$');

/// Reads a whole number the user typed in either digit set.
int? appParseInt(String? input) {
  if (input == null) return null;
  final double? value = appParseNumber(input);
  if (value == null || value != value.roundToDouble()) return null;
  return value.round();
}

/// The one retry label every error state uses.
String appRetryLabel(BuildContext context) =>
    appText(context, 'Try again', 'حاول مرة أخرى');

/// The one "could not load" line every failed card uses.
String appLoadFailedLabel(BuildContext context) =>
    appText(context, 'Could not load this data', 'تعذر تحميل البيانات');
