import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/sleep_record.dart';
import 'package:healthylife/services/local_sleep_repository.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalSleepRepository repository;
  final DateTime now = DateTime.now();

  // The fixture night has to be one that has already finished. LocalSleepRepository
  // refuses a wake-up time in the future, and the old fixture ("yesterday 23:00 to
  // today 07:00") was in the future every time the suite ran between midnight and
  // 07:00, so these tests passed or failed depending on the hour of the run.
  //
  // The night now ends two mornings ago, so the wake-up time is in the past at
  // every hour of every day. Only the calendar date moves with the run; no
  // assertion below looks at today's date, and the guard test at the top of the
  // file keeps the fixture honest.
  final DateTime bed = DateTime(now.year, now.month, now.day - 2, 23);
  final DateTime wake = DateTime(now.year, now.month, now.day - 1, 7);

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    repository = LocalSleepRepository();
  });

  group('records', () {
    test('the fixture night has already finished', () {
      // Why the rest of this file cannot depend on the hour: the wake-up time is
      // always in the past, and the repository only rejects a future one.
      expect(wake.isAfter(DateTime.now()), isFalse);
      expect(wake.isAfter(bed), isTrue);
      expect(wake.difference(bed).inHours, 8);
    });

    test('a record is stored with trimmed notes', () async {
      final SleepRecord record = await repository.addRecord(
        startAt: bed,
        wakeUpAt: wake,
        quality: SleepQuality.good,
        notes: '  نوم متقطع  ',
      );

      expect(record.notes, 'نوم متقطع');
      expect(record.durationMinutes, 8 * 60);
      final List<SleepRecord> records = await repository.getRecords();
      expect(records.single.id, record.id);
    });

    test('records come back newest first', () async {
      await repository.addRecord(
        startAt: bed.subtract(const Duration(days: 2)),
        wakeUpAt: wake.subtract(const Duration(days: 2)),
        quality: SleepQuality.fair,
        notes: '',
      );
      await repository.addRecord(
        startAt: bed,
        wakeUpAt: wake,
        quality: SleepQuality.excellent,
        notes: '',
      );

      final List<SleepRecord> records = await repository.getRecords();
      expect(records.first.startAt, bed);
      expect(records.last.quality, SleepQuality.fair);
    });

    test('a wake-up time before bedtime is refused', () async {
      await expectLater(
        repository.addRecord(
          startAt: wake,
          wakeUpAt: bed,
          quality: SleepQuality.good,
          notes: '',
        ),
        throwsArgumentError,
      );
    });

    test('a wake-up time in the future is refused', () async {
      await expectLater(
        repository.addRecord(
          startAt: now.subtract(const Duration(hours: 2)),
          wakeUpAt: now.add(const Duration(hours: 2)),
          quality: SleepQuality.good,
          notes: '',
        ),
        throwsArgumentError,
      );
    });

    test('a sleep longer than a day is refused', () async {
      await expectLater(
        repository.addRecord(
          startAt: now.subtract(const Duration(hours: 40)),
          wakeUpAt: now.subtract(const Duration(hours: 1)),
          quality: SleepQuality.poor,
          notes: '',
        ),
        throwsArgumentError,
      );
    });

    test('the same bedtime and wake-up time is refused', () async {
      await expectLater(
        repository.addRecord(
          startAt: bed,
          wakeUpAt: bed,
          quality: SleepQuality.good,
          notes: '',
        ),
        throwsArgumentError,
      );
    });

    test('a record can be edited and its notes are trimmed', () async {
      final SleepRecord record = await repository.addRecord(
        startAt: bed,
        wakeUpAt: wake,
        quality: SleepQuality.good,
        notes: '',
      );

      await repository.updateRecord(
        SleepRecord(
          id: record.id,
          startAt: record.startAt,
          wakeUpAt: record.wakeUpAt,
          quality: SleepQuality.poor,
          notes: '  حلم  ',
          createdAt: record.createdAt,
          updatedAt: record.updatedAt,
        ),
      );

      final SleepRecord updated = (await repository.getRecords()).single;
      expect(updated.quality, SleepQuality.poor);
      expect(updated.notes, 'حلم');
      expect(updated.createdAt, record.createdAt);
    });

    test('editing a record that is not there throws', () async {
      final SleepRecord ghost = SleepRecord(
        id: 'ghost',
        startAt: bed,
        wakeUpAt: wake,
        quality: SleepQuality.good,
        notes: '',
        createdAt: bed,
        updatedAt: wake,
      );

      await expectLater(
        repository.updateRecord(ghost),
        throwsStateError,
      );
    });

    test('editing to an impossible time is refused before anything changes', () async {
      final SleepRecord record = await repository.addRecord(
        startAt: bed,
        wakeUpAt: wake,
        quality: SleepQuality.good,
        notes: '',
      );

      await expectLater(
        repository.updateRecord(
          SleepRecord(
            id: record.id,
            startAt: record.startAt,
            wakeUpAt: bed,
            quality: record.quality,
            notes: record.notes,
            createdAt: record.createdAt,
            updatedAt: record.updatedAt,
          ),
        ),
        throwsArgumentError,
      );

      expect((await repository.getRecords()).single.wakeUpAt, wake);
    });

    test('a record can be deleted, and an unknown id does nothing', () async {
      final SleepRecord record = await repository.addRecord(
        startAt: bed,
        wakeUpAt: wake,
        quality: SleepQuality.good,
        notes: '',
      );

      await repository.deleteRecord('missing');
      expect((await repository.getRecords()).length, 1);

      await repository.deleteRecord(record.id);
      expect(await repository.getRecords(), isEmpty);
    });

    test('a record is found by its id, and a missing id gives null', () async {
      final SleepRecord record = await repository.addRecord(
        startAt: bed,
        wakeUpAt: wake,
        quality: SleepQuality.good,
        notes: '',
      );

      expect((await repository.getRecordById(record.id))!.id, record.id);
      expect(await repository.getRecordById('missing'), isNull);
    });

    test('a night is listed under the day it started', () async {
      // Comparing the wake-up date was a bug: a night that began at 23:00 was
      // listed under the next morning instead of the evening it belonged to.
      await repository.addRecord(
        startAt: bed,
        wakeUpAt: wake,
        quality: SleepQuality.good,
        notes: '',
      );

      final DateTime bedDay = DateTime(bed.year, bed.month, bed.day);
      expect((await repository.getRecordsForDate(bedDay)).length, 1);
      expect(
        await repository.getRecordsForDate(
          DateTime(wake.year, wake.month, wake.day),
        ),
        isEmpty,
      );
    });

    test('stored rows that make no sense are skipped, not shown', () async {
      final Map<String, dynamic> good = SleepRecord(
        id: 'good',
        startAt: bed,
        wakeUpAt: wake,
        quality: SleepQuality.good,
        notes: '',
        createdAt: bed,
        updatedAt: wake,
      ).toJson();
      final Map<String, dynamic> backwards = SleepRecord(
        id: 'backwards',
        startAt: wake,
        wakeUpAt: bed,
        quality: SleepQuality.good,
        notes: '',
        createdAt: bed,
        updatedAt: wake,
      ).toJson();
      final Map<String, dynamic> tooLong = SleepRecord(
        id: 'too_long',
        startAt: bed.subtract(const Duration(hours: 30)),
        wakeUpAt: wake,
        quality: SleepQuality.good,
        notes: '',
        createdAt: bed,
        updatedAt: wake,
      ).toJson();
      SharedPreferences.setMockInitialValues(<String, Object>{
        'healthylife.sleep.records.v1': jsonEncode(<dynamic>[
          good,
          backwards,
          tooLong,
          'not a map',
        ]),
      });
      PrefsCache.clear();

      final List<SleepRecord> records = await repository.getRecords();
      expect(records.map((SleepRecord r) => r.id), <String>['good']);
    });

    test('a record older than the retention window is dropped on write', () async {
      final DateTime oldWake = now.subtract(const Duration(days: 800));

      await repository.addRecord(
        startAt: oldWake.subtract(const Duration(hours: 8)),
        wakeUpAt: oldWake,
        quality: SleepQuality.good,
        notes: '',
      );

      expect(await repository.getRecords(), isEmpty);
    });
  });

  group('goal', () {
    test('the default goal is eight hours and is not a custom goal', () async {
      expect(await repository.getSleepGoalMinutes(), 8 * 60);
      expect(await repository.hasCustomSleepGoal(), isFalse);
    });

    test('a saved goal is used and counts as custom', () async {
      await repository.saveSleepGoalMinutes(450);

      expect(await repository.getSleepGoalMinutes(), 450);
      expect(await repository.hasCustomSleepGoal(), isTrue);
    });

    test('a goal outside one to twenty-four hours is refused', () async {
      await expectLater(
        repository.saveSleepGoalMinutes(30),
        throwsArgumentError,
      );
      await expectLater(
        repository.saveSleepGoalMinutes(25 * 60),
        throwsArgumentError,
      );

      expect(await repository.getSleepGoalMinutes(), 8 * 60);
    });

    test('a stored goal outside the window falls back to eight hours', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'healthylife.sleep.goal_minutes.v1': 10,
      });

      expect(await repository.getSleepGoalMinutes(), 8 * 60);
      expect(await repository.hasCustomSleepGoal(), isTrue);
    });
  });
}
