/// One body-weight measurement the user saved in the Progress module.
///
/// [weightKg] is always kilograms, whatever the user typed, so the stored
/// value never depends on the unit shown on screen. [recordedAt] is when the
/// measurement was taken (the date the user picks); [createdAt] and
/// [updatedAt] describe the record itself.
class WeightEntry {
  const WeightEntry({
    required this.id,
    required this.weightKg,
    required this.recordedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final double weightKg;
  final DateTime recordedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  WeightEntry copyWith({
    double? weightKg,
    DateTime? recordedAt,
    DateTime? updatedAt,
  }) => WeightEntry(
    id: id,
    weightKg: weightKg ?? this.weightKg,
    recordedAt: recordedAt ?? this.recordedAt,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'weightKg': weightKg,
    'recordedAt': recordedAt.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory WeightEntry.fromJson(Map<String, dynamic> json) {
    final recordedAt = DateTime.parse(json['recordedAt'] as String);
    final createdAt =
        DateTime.tryParse(json['createdAt'] as String? ?? '') ?? recordedAt;
    final updatedAt =
        DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? createdAt;
    return WeightEntry(
      id: json['id'] as String,
      weightKg: (json['weightKg'] as num).toDouble(),
      recordedAt: recordedAt,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

/// A bathroom scale reports one decimal, and anything outside this range is a
/// typo rather than a measurement.
const double weightMinKg = 20;
const double weightMaxKg = 500;

DateTime weightDateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

bool weightSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// 86.4 — one decimal, the precision a scale reports.
String weightFormatKg(double kg) => kg.toStringAsFixed(1);

/// "+0.8", "−0.8" or "0.0". A real minus sign (U+2212) matches the rest of the
/// app and keeps the sign readable inside Arabic text.
String weightFormatSignedKg(double delta) {
  if (delta.abs() < 0.05) return '0.0';
  final magnitude = delta.abs().toStringAsFixed(1);
  return delta > 0 ? '+$magnitude' : '−$magnitude';
}

/// Wraps a signed number in Unicode isolates so an Arabic sentence keeps
/// "−0.8" in that order instead of flipping the sign to the end.
String weightBidiNumber(String value) => '\u2066$value\u2069';

const List<String> _arabicMonths = <String>[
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

const List<String> _englishMonths = <String>[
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

/// "4 ديسمبر 2026" / "Dec 4, 2026".
String weightFormatDate(DateTime date, {required bool isArabic}) {
  if (isArabic) {
    return '${date.day} ${_arabicMonths[date.month - 1]} ${date.year}';
  }
  return '${_englishMonths[date.month - 1]} ${date.day}, ${date.year}';
}

/// "4 ديسمبر" / "Dec 4" — for chart axes and tight rows.
String weightFormatShortDate(DateTime date, {required bool isArabic}) {
  if (isArabic) return '${date.day} ${_arabicMonths[date.month - 1]}';
  return '${_englishMonths[date.month - 1]} ${date.day}';
}
