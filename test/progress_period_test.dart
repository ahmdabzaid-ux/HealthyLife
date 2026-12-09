import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/screens/progress/progress_period.dart';

void main() {
  final DateTime now = DateTime(2026, 12, 9, 15, 30);

  group('progressPeriodRange', () {
    test('each fixed period ends tomorrow and counts today', () {
      for (final (period, days) in <(ProgressPeriod, int)>[
        (ProgressPeriod.week, 7),
        (ProgressPeriod.month, 30),
        (ProgressPeriod.threeMonths, 90),
      ]) {
        final range = progressPeriodRange(period: period, now: now);
        expect(range.end, DateTime(2026, 12, 10));
        // Counted back from today, not from tomorrow, and by calendar day so
        // a daylight-saving change cannot shift it.
        expect(range.start, DateTime(2026, 12, 9 - (days - 1)));
      }
    });

    test('a custom range is used as given and ends the day after its last day',
        () {
      final range = progressPeriodRange(
        period: ProgressPeriod.custom,
        customRange: DateTimeRange(
          start: DateTime(2026, 11, 1, 22),
          end: DateTime(2026, 11, 20, 4),
        ),
        now: now,
      );
      expect(range.start, DateTime(2026, 11, 1));
      expect(range.end, DateTime(2026, 11, 21));
    });

    test('a custom range that runs past today is cut off at tomorrow', () {
      final range = progressPeriodRange(
        period: ProgressPeriod.custom,
        customRange: DateTimeRange(
          start: DateTime(2026, 12, 1),
          end: DateTime(2027, 3, 1),
        ),
        now: now,
      );
      expect(range.start, DateTime(2026, 12, 1));
      expect(range.end, DateTime(2026, 12, 10));
    });

    test('custom with no range falls back to the month window', () {
      final range = progressPeriodRange(period: ProgressPeriod.custom, now: now);
      expect(range.end, DateTime(2026, 12, 10));
      expect(range.start, DateTime(2026, 11, 10));
    });

    test('a range that starts and ends today still covers today', () {
      final range = progressPeriodRange(
        period: ProgressPeriod.custom,
        customRange: DateTimeRange(
          start: DateTime(2026, 12, 9),
          end: DateTime(2026, 12, 9),
        ),
        now: now,
      );
      expect(range.start, DateTime(2026, 12, 9));
      expect(range.end, DateTime(2026, 12, 10));
    });

    test('period days match the windows', () {
      expect(progressPeriodDays(ProgressPeriod.week), 7);
      expect(progressPeriodDays(ProgressPeriod.month), 30);
      expect(progressPeriodDays(ProgressPeriod.threeMonths), 90);
      expect(progressPeriodDays(ProgressPeriod.custom), 30);
    });
  });
}
