/// Small formatting helpers shared by the Progress screens.
///
/// Arabic counts need the right plural form: "3 أيام" but "22 يوم". English
/// only needs singular and plural, so one helper covers both languages.
String progressCountLabel(
  int count, {
  required bool isArabic,
  required String enOne,
  required String enMany,
  required String arOne,
  required String arTwo,
  required String arFew,
  required String arMany,
}) {
  if (!isArabic) return count == 1 ? enOne : enMany;
  if (count == 1) return arOne;
  if (count == 2) return arTwo;
  if (count >= 3 && count <= 10) return arFew;
  return arMany;
}

String progressDaysLabel(int count, {required bool isArabic}) =>
    progressCountLabel(
      count,
      isArabic: isArabic,
      enOne: 'day',
      enMany: 'days',
      arOne: 'يوم',
      arTwo: 'يومين',
      arFew: 'أيام',
      arMany: 'يوم',
    );

String progressSessionsLabel(int count, {required bool isArabic}) =>
    progressCountLabel(
      count,
      isArabic: isArabic,
      enOne: 'session',
      enMany: 'sessions',
      arOne: 'جلسة',
      arTwo: 'جلستين',
      arFew: 'جلسات',
      arMany: 'جلسة',
    );

String progressNightsLabel(int count, {required bool isArabic}) =>
    progressCountLabel(
      count,
      isArabic: isArabic,
      enOne: 'night',
      enMany: 'nights',
      arOne: 'ليلة',
      arTwo: 'ليلتين',
      arFew: 'ليالي',
      arMany: 'ليلة',
    );

/// 425 -> "7:05", so a sleep average reads as a clock time instead of a
/// sentence that does not fit a small card.
String progressClockDuration(int totalMinutes) {
  final safe = totalMinutes < 0 ? 0 : totalMinutes;
  final hours = safe ~/ 60;
  final minutes = safe % 60;
  return '$hours:${minutes.toString().padLeft(2, '0')}';
}

/// "1,980" — thousands separators for calories and other large counts.
String progressThousands(num value) {
  final rounded = value.round().toString();
  return rounded.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (match) => ',',
  );
}
