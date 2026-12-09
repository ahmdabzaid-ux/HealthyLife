import 'package:flutter_test/flutter_test.dart';

import 'package:healthylife/models/water_entry.dart';

void main() {
  group('WaterEntry', () {
    test('survives a round trip through JSON', () {
      final WaterEntry entry = WaterEntry(
        id: 'w1',
        amountMl: 250,
        dateTime: DateTime(2026, 12, 6, 9, 15),
      );

      final WaterEntry back = WaterEntry.fromJson(entry.toJson());

      expect(back.id, 'w1');
      expect(back.amountMl, 250);
      expect(back.dateTime, DateTime(2026, 12, 6, 9, 15));
    });

    test('reads an amount stored as a double', () {
      final WaterEntry entry = WaterEntry.fromJson(<String, dynamic>{
        'id': 'w2',
        'amountMl': 300.0,
        'dateTime': '2026-12-06T09:15:00.000',
      });

      expect(entry.amountMl, 300);
      expect(entry.dateTime, DateTime(2026, 12, 6, 9, 15));
    });

    test('copyWith changes one field and keeps the id', () {
      final WaterEntry entry = WaterEntry(
        id: 'w3',
        amountMl: 250,
        dateTime: DateTime(2026, 12, 6, 9, 15),
      );

      final WaterEntry bigger = entry.copyWith(amountMl: 500);
      expect(bigger.id, 'w3');
      expect(bigger.amountMl, 500);
      expect(bigger.dateTime, entry.dateTime);

      final WaterEntry moved = entry.copyWith(
        dateTime: DateTime(2026, 12, 7, 8),
      );
      expect(moved.amountMl, 250);
      expect(moved.dateTime, DateTime(2026, 12, 7, 8));

      expect(entry.copyWith().amountMl, 250);
    });

    test('a zero or negative amount is stored as written', () {
      final WaterEntry zero = WaterEntry(
        id: 'w4',
        amountMl: 0,
        dateTime: DateTime(2026, 12, 6),
      );
      expect(WaterEntry.fromJson(zero.toJson()).amountMl, 0);

      final WaterEntry negative = WaterEntry(
        id: 'w5',
        amountMl: -250,
        dateTime: DateTime(2026, 12, 6),
      );
      expect(WaterEntry.fromJson(negative.toJson()).amountMl, -250);
    });
  });

  group('waterDayKey', () {
    test('pads month and day', () {
      expect(waterDayKey(DateTime(2026, 1, 5)), '2026-01-05');
      expect(waterDayKey(DateTime(2026, 12, 31)), '2026-12-31');
      expect(waterDayKey(DateTime(2026, 12, 6, 23, 59)), '2026-12-06');
    });
  });

  group('WaterGoal', () {
    test('the day key ignores the time of day', () {
      final WaterGoal goal = WaterGoal(
        effectiveFrom: DateTime(2026, 12, 6, 18, 30),
        goalMl: 2500,
      );

      expect(goal.dayKey, '2026-12-06');
      expect(goal.toJson()['effectiveFrom'], '2026-12-06');
    });

    test('survives a round trip through JSON', () {
      final WaterGoal goal = WaterGoal(
        effectiveFrom: DateTime(2026, 12, 6),
        goalMl: 2500,
      );

      final WaterGoal back = WaterGoal.fromJson(goal.toJson());
      expect(back.effectiveFrom, DateTime(2026, 12, 6));
      expect(back.goalMl, 2500);
    });

    test('copyWith changes one field', () {
      final WaterGoal goal = WaterGoal(
        effectiveFrom: DateTime(2026, 12, 6),
        goalMl: 2000,
      );

      expect(goal.copyWith(goalMl: 3000).goalMl, 3000);
      expect(goal.copyWith(goalMl: 3000).effectiveFrom, DateTime(2026, 12, 6));
      expect(goal.copyWith().goalMl, 2000);
    });

    test('no goal means no answer', () {
      expect(WaterGoal.effectiveFor(<WaterGoal>[], DateTime(2026, 12, 6)), isNull);
    });

    test('a goal that starts later does not apply yet', () {
      final List<WaterGoal> goals = <WaterGoal>[
        WaterGoal(effectiveFrom: DateTime(2026, 12, 7), goalMl: 3000),
      ];

      expect(WaterGoal.effectiveFor(goals, DateTime(2026, 12, 6)), isNull);
      expect(WaterGoal.effectiveFor(goals, DateTime(2026, 12, 7)), 3000);
      expect(WaterGoal.effectiveFor(goals, DateTime(2026, 12, 8)), 3000);
    });

    test('the newest goal that has started wins, whatever the order', () {
      final List<WaterGoal> goals = <WaterGoal>[
        WaterGoal(effectiveFrom: DateTime(2026, 8, 10), goalMl: 2000),
        WaterGoal(effectiveFrom: DateTime(2026, 8, 1), goalMl: 1500),
        WaterGoal(effectiveFrom: DateTime(2026, 8, 5), goalMl: 1800),
      ];

      expect(WaterGoal.effectiveFor(goals, DateTime(2026, 8, 12)), 2000);
      expect(WaterGoal.effectiveFor(goals, DateTime(2026, 8, 7)), 1800);
      expect(WaterGoal.effectiveFor(goals, DateTime(2026, 8, 1)), 1500);
      expect(WaterGoal.effectiveFor(goals, DateTime(2026, 7, 31)), isNull);
    });

    test('a goal set later in the day still applies that morning', () {
      final List<WaterGoal> goals = <WaterGoal>[
        WaterGoal(effectiveFrom: DateTime(2026, 8, 1, 9), goalMl: 1500),
        WaterGoal(effectiveFrom: DateTime(2026, 8, 10, 21, 30), goalMl: 2200),
      ];

      expect(WaterGoal.effectiveFor(goals, DateTime(2026, 8, 10)), 2200);
      expect(WaterGoal.effectiveFor(goals, DateTime(2026, 8, 9, 23)), 1500);
    });
  });

  group('waterFormatAmount', () {
    test('millilitres below one litre', () {
      expect(waterFormatAmount(0), '0 ml');
      expect(waterFormatAmount(250), '250 ml');
      expect(waterFormatAmount(999), '999 ml');
    });

    test('litres from one litre up', () {
      expect(waterFormatAmount(1000), '1 L');
      expect(waterFormatAmount(2000), '2 L');
      expect(waterFormatAmount(1300), '1.3 L');
      expect(waterFormatAmount(1500), '1.5 L');
      expect(waterFormatAmount(2500), '2.5 L');
    });

    test('a negative amount still prints', () {
      expect(waterFormatAmount(-250), '-250 ml');
    });
  });

  group('waterFormatLiters', () {
    test('drops the decimal for whole litres', () {
      expect(waterFormatLiters(0), '0');
      expect(waterFormatLiters(1000), '1');
      expect(waterFormatLiters(2000), '2');
    });

    test('keeps one decimal otherwise', () {
      expect(waterFormatLiters(500), '0.5');
      expect(waterFormatLiters(1500), '1.5');
      expect(waterFormatLiters(250), '0.3');
    });
  });

  group('waterSameDay', () {
    test('compares the calendar day only', () {
      expect(
        waterSameDay(
          DateTime(2026, 12, 6, 0, 1),
          DateTime(2026, 12, 6, 23, 59),
        ),
        isTrue,
      );
      expect(
        waterSameDay(DateTime(2026, 12, 6), DateTime(2026, 12, 7)),
        isFalse,
      );
      expect(
        waterSameDay(DateTime(2025, 12, 6), DateTime(2026, 12, 6)),
        isFalse,
      );
    });
  });
}
