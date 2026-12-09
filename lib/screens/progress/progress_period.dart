import 'package:flutter/material.dart';

import '../../models/weight_entry.dart';

/// The window the progress and analytics pages look at.
///
/// Both pages offer the same choices, so the enum and the maths behind it live
/// here instead of once in each screen.
enum ProgressPeriod { week, month, threeMonths, custom }

/// How many days back a period looks, counting today.
int progressPeriodDays(ProgressPeriod period) => switch (period) {
  ProgressPeriod.week => 7,
  ProgressPeriod.month => 30,
  ProgressPeriod.threeMonths => 90,
  ProgressPeriod.custom => 30,
};

/// The window [period] covers. It ends tomorrow so that today is included.
DateTimeRange progressPeriodRange({
  required ProgressPeriod period,
  DateTimeRange? customRange,
  DateTime? now,
}) {
  final today = weightDateOnly(now ?? DateTime.now());
  final tomorrow = DateTime(today.year, today.month, today.day + 1);
  if (period == ProgressPeriod.custom && customRange != null) {
    final start = weightDateOnly(customRange.start);
    final end = DateTime(
      customRange.end.year,
      customRange.end.month,
      customRange.end.day + 1,
    );
    return DateTimeRange(
      start: start,
      end: end.isAfter(tomorrow) ? tomorrow : end,
    );
  }
  final days = progressPeriodDays(period);
  return DateTimeRange(
    start: DateTime(today.year, today.month, today.day - (days - 1)),
    end: tomorrow,
  );
}
