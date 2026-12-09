import 'package:flutter_test/flutter_test.dart';

import 'package:healthylife/models/sleep_record.dart';

SleepRecord _record({
  String id = 's1',
  DateTime? startAt,
  DateTime? wakeUpAt,
  SleepQuality quality = SleepQuality.good,
  String notes = '',
  DateTime? createdAt,
  DateTime? updatedAt,
}) {
  final DateTime start = startAt ?? DateTime(2026, 12, 6, 23);
  final DateTime wake = wakeUpAt ?? DateTime(2026, 12, 7, 7);
  return SleepRecord(
    id: id,
    startAt: start,
    wakeUpAt: wake,
    quality: quality,
    notes: notes,
    createdAt: createdAt ?? start,
    updatedAt: updatedAt ?? wake,
  );
}

void main() {
  group('SleepRecord JSON', () {
    test('survives a round trip', () {
      final SleepRecord record = _record(
        id: 's9',
        startAt: DateTime(2026, 12, 6, 23, 15),
        wakeUpAt: DateTime(2026, 12, 7, 6, 45),
        quality: SleepQuality.excellent,
        notes: 'نوم هادئ',
        createdAt: DateTime(2026, 12, 7, 7),
        updatedAt: DateTime(2026, 12, 7, 8),
      );

      final SleepRecord back = SleepRecord.fromJson(record.toJson());

      expect(back.id, 's9');
      expect(back.startAt, DateTime(2026, 12, 6, 23, 15));
      expect(back.wakeUpAt, DateTime(2026, 12, 7, 6, 45));
      expect(back.quality, SleepQuality.excellent);
      expect(back.notes, 'نوم هادئ');
      expect(back.createdAt, DateTime(2026, 12, 7, 7));
      expect(back.updatedAt, DateTime(2026, 12, 7, 8));
    });

    test('a missing quality reads as good', () {
      final SleepRecord back = SleepRecord.fromJson(<String, dynamic>{
        'id': 's2',
        'startAt': '2026-12-06T23:00:00.000',
        'wakeUpAt': '2026-12-07T07:00:00.000',
      });

      expect(back.quality, SleepQuality.good);
      expect(back.notes, '');
    });

    test('an unknown quality reads as good instead of crashing', () {
      final SleepRecord back = SleepRecord.fromJson(<String, dynamic>{
        'id': 's3',
        'startAt': '2026-12-06T23:00:00.000',
        'wakeUpAt': '2026-12-07T07:00:00.000',
        'quality': 'amazing',
        'notes': null,
      });

      expect(back.quality, SleepQuality.good);
      expect(back.notes, '');
    });

    test('missing timestamps fall back to the bedtime', () {
      final SleepRecord back = SleepRecord.fromJson(<String, dynamic>{
        'id': 's4',
        'startAt': '2026-12-06T23:00:00.000',
        'wakeUpAt': '2026-12-07T07:00:00.000',
      });

      expect(back.createdAt, DateTime(2026, 12, 6, 23));
      expect(back.updatedAt, DateTime(2026, 12, 6, 23));
    });

    test('a missing updatedAt falls back to createdAt', () {
      final SleepRecord back = SleepRecord.fromJson(<String, dynamic>{
        'id': 's5',
        'startAt': '2026-12-06T23:00:00.000',
        'wakeUpAt': '2026-12-07T07:00:00.000',
        'createdAt': '2026-12-07T07:30:00.000',
      });

      expect(back.createdAt, DateTime(2026, 12, 7, 7, 30));
      expect(back.updatedAt, DateTime(2026, 12, 7, 7, 30));
    });
  });

  group('SleepRecord length', () {
    test('a night that crosses midnight', () {
      expect(_record().durationMinutes, 8 * 60);
    });

    test('a nap inside one day', () {
      expect(
        _record(
          startAt: DateTime(2026, 12, 6, 14),
          wakeUpAt: DateTime(2026, 12, 6, 15, 30),
        ).durationMinutes,
        90,
      );
    });

    test('bedtime and wake-up at the same minute is zero', () {
      expect(
        _record(
          startAt: DateTime(2026, 12, 6, 22),
          wakeUpAt: DateTime(2026, 12, 6, 22),
        ).durationMinutes,
        0,
      );
    });

    test('seconds are ignored', () {
      expect(
        _record(
          startAt: DateTime(2026, 12, 6, 23, 0, 59),
          wakeUpAt: DateTime(2026, 12, 7, 7, 0, 1),
        ).durationMinutes,
        8 * 60,
      );
    });

    test('the sleep date is the bedtime day', () {
      expect(_record().sleepDate, DateTime(2026, 12, 6));
    });
  });

  group('sleepWallClockMinutes', () {
    test('counts clock time across midnight', () {
      expect(
        sleepWallClockMinutes(
          DateTime(2026, 12, 6, 23),
          DateTime(2026, 12, 7, 7),
        ),
        480,
      );
    });

    test('a wake-up earlier the same day comes out negative', () {
      expect(
        sleepWallClockMinutes(
          DateTime(2026, 12, 6, 8),
          DateTime(2026, 12, 6, 7),
        ),
        -60,
      );
    });

    test('a gap of more than one day is counted in full', () {
      expect(
        sleepWallClockMinutes(
          DateTime(2026, 12, 1, 23),
          DateTime(2026, 12, 3, 7),
        ),
        32 * 60,
      );
    });

    test('month and year boundaries do not confuse the day gap', () {
      expect(
        sleepWallClockMinutes(
          DateTime(2026, 12, 31, 23),
          DateTime(2027, 1, 1, 7),
        ),
        480,
      );
      expect(
        sleepWallClockMinutes(
          DateTime(2026, 2, 28, 22),
          DateTime(2026, 3, 1, 6),
        ),
        480,
      );
    });
  });

  group('sleepFormatDuration', () {
    test('nothing or less reads as zero', () {
      expect(sleepFormatDuration(0), '0m');
      expect(sleepFormatDuration(-30), '0m');
    });

    test('minutes only, hours only, and both', () {
      expect(sleepFormatDuration(45), '45m');
      expect(sleepFormatDuration(60), '1h');
      expect(sleepFormatDuration(90), '1h 30m');
      expect(sleepFormatDuration(480), '8h');
      expect(sleepFormatDuration(1440), '24h');
      expect(sleepFormatDuration(1500), '25h');
    });
  });

  group('sleepFormatDate', () {
    test('writes the month in English', () {
      expect(sleepFormatDate(DateTime(2026, 12, 6)), 'Dec 6, 2026');
      expect(sleepFormatDate(DateTime(2026, 1, 1)), 'Jan 1, 2026');
      expect(sleepFormatDate(DateTime(2027, 7, 31)), 'Jul 31, 2027');
    });
  });

  test('sleepDateOnly drops the time', () {
    expect(
      sleepDateOnly(DateTime(2026, 12, 6, 23, 59, 59)),
      DateTime(2026, 12, 6),
    );
  });
}
