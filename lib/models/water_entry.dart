class WaterEntry {
  const WaterEntry({
    required this.id,
    required this.amountMl,
    required this.dateTime,
  });

  final String id;
  final int amountMl;
  final DateTime dateTime;

  WaterEntry copyWith({int? amountMl, DateTime? dateTime}) => WaterEntry(
    id: id,
    amountMl: amountMl ?? this.amountMl,
    dateTime: dateTime ?? this.dateTime,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'amountMl': amountMl,
    'dateTime': dateTime.toIso8601String(),
  };

  factory WaterEntry.fromJson(Map<String, dynamic> json) => WaterEntry(
    id: json['id'] as String,
    amountMl: (json['amountMl'] as num).toInt(),
    dateTime: DateTime.parse(json['dateTime'] as String),
  );
}

/// The daily water goal, with the day it starts applying.
///
/// A goal is stored as history rather than as one number, the same way
/// [NutritionTargets] is: changing the goal today must not rewrite what the
/// app shows for last week.
class WaterGoal {
  const WaterGoal({required this.effectiveFrom, required this.goalMl});

  final DateTime effectiveFrom;
  final int goalMl;

  WaterGoal copyWith({DateTime? effectiveFrom, int? goalMl}) => WaterGoal(
    effectiveFrom: effectiveFrom ?? this.effectiveFrom,
    goalMl: goalMl ?? this.goalMl,
  );

  /// Day key, so two goals saved for the same day replace each other.
  String get dayKey => waterDayKey(effectiveFrom);

  Map<String, dynamic> toJson() => <String, dynamic>{
    'effectiveFrom': waterDayKey(effectiveFrom),
    'goalMl': goalMl,
  };

  factory WaterGoal.fromJson(Map<String, dynamic> json) => WaterGoal(
    effectiveFrom: DateTime.parse(json['effectiveFrom'] as String),
    goalMl: (json['goalMl'] as num).toInt(),
  );

  /// The goal that applies on [date], or null when no goal had started yet.
  static int? effectiveFor(List<WaterGoal> goals, DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    WaterGoal? selected;
    for (final goal in goals) {
      final from = DateTime(
        goal.effectiveFrom.year,
        goal.effectiveFrom.month,
        goal.effectiveFrom.day,
      );
      if (from.isAfter(day)) continue;
      if (selected == null || from.isAfter(selected.effectiveFrom)) {
        selected = goal;
      }
    }
    return selected?.goalMl;
  }
}

String waterDayKey(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-'
    '${value.month.toString().padLeft(2, '0')}-'
    '${value.day.toString().padLeft(2, '0')}';

String waterFormatAmount(int amountMl) {
  final double liters = amountMl / 1000;
  if (amountMl >= 1000) {
    if (liters == liters.roundToDouble()) return '${liters.toInt()} L';
    return '${liters.toStringAsFixed(1)} L';
  }
  return '$amountMl ml';
}

String waterFormatLiters(int amountMl) {
  final value = amountMl / 1000;
  if (value == value.roundToDouble()) return '${value.toInt()}';
  return value.toStringAsFixed(1);
}

bool waterSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
