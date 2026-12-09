import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/models/water_entry.dart';
import 'package:healthylife/services/local_water_repository.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/secure_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalWaterRepository repository;
  final DateTime today = DateTime.now();
  final DateTime yesterday = DateTime(
    today.year,
    today.month,
    today.day - 1,
  );

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    repository = LocalWaterRepository();
  });

  group('entries', () {
    test('a new entry is stored and read back', () async {
      final WaterEntry entry = await repository.addEntry(
        amountMl: 250,
        dateTime: today,
      );

      expect(entry.amountMl, 250);
      final List<WaterEntry> entries = await repository.getEntries();
      expect(entries.single.id, entry.id);
      expect(entries.single.amountMl, 250);
    });

    test('entries come back newest first', () async {
      await repository.addEntry(amountMl: 250, dateTime: yesterday);
      await repository.addEntry(amountMl: 500, dateTime: today);

      expect(
        (await repository.getEntries()).map((WaterEntry e) => e.amountMl),
        <int>[500, 250],
      );
    });

    test('a zero or negative amount is refused', () async {
      await expectLater(
        repository.addEntry(amountMl: 0, dateTime: today),
        throwsArgumentError,
      );
      await expectLater(
        repository.addEntry(amountMl: -250, dateTime: today),
        throwsArgumentError,
      );

      expect(await repository.getEntries(), isEmpty);
    });

    test('a deleted entry is gone and an unknown id does nothing', () async {
      final WaterEntry entry = await repository.addEntry(
        amountMl: 250,
        dateTime: today,
      );

      await repository.deleteEntry(entry.id);
      await repository.deleteEntry('missing');

      expect(await repository.getEntries(), isEmpty);
    });

    test('an entry can be edited', () async {
      final WaterEntry entry = await repository.addEntry(
        amountMl: 250,
        dateTime: today,
      );

      await repository.updateEntry(entry.copyWith(amountMl: 400));

      expect((await repository.getEntries()).single.amountMl, 400);
    });

    test('editing an entry that is not there throws', () async {
      final WaterEntry ghost = WaterEntry(
        id: 'ghost',
        amountMl: 250,
        dateTime: today,
      );

      await expectLater(
        repository.updateEntry(ghost),
        throwsStateError,
      );
    });

    test('an entry older than the retention window is dropped on write', () async {
      final DateTime tooOld = today.subtract(const Duration(days: 800));

      await repository.addEntry(amountMl: 250, dateTime: tooOld);

      expect(await repository.getEntries(), isEmpty);
    });

    test('one unreadable row does not hide the good ones', () async {
      final Map<String, dynamic> good = WaterEntry(
        id: 'good',
        amountMl: 250,
        dateTime: today,
      ).toJson();
      SharedPreferences.setMockInitialValues(<String, Object>{
        'healthylife.water.entries.v1': jsonEncode(<dynamic>[
          <String, dynamic>{'id': 1, 'amountMl': 'lots', 'dateTime': 'nope'},
          'not a map',
          good,
        ]),
      });
      PrefsCache.clear();

      final List<WaterEntry> entries = await repository.getEntries();
      expect(entries.single.id, 'good');
    });

    test('the returned list is a copy the caller can change', () async {
      await repository.addEntry(amountMl: 250, dateTime: today);

      final List<WaterEntry> first = await repository.getEntries();
      first.clear();

      expect((await repository.getEntries()).length, 1);
    });
  });

  group('goal', () {
    test('with no goal saved and no body weight there is no goal', () async {
      expect(await repository.getDailyGoalMl(), isNull);
      expect(await repository.getDailyGoalMlFor(yesterday), isNull);
    });

    test('a goal written by an older build is still used', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'healthylife.water.goalMl.v1': 2000,
      });
      PrefsCache.clear();

      expect(await repository.getDailyGoalMlFor(today), 2000);
    });

    test('clearing the goal removes it', () async {
      await repository.setDailyGoalMl(2500);
      expect(await repository.getDailyGoalMl(), 2500);

      await repository.setDailyGoalMl(null);
      expect(await repository.getDailyGoalMl(), isNull);

      await repository.setDailyGoalMl(2500);
      await repository.setDailyGoalMl(0);
      expect(await repository.getDailyGoalMl(), isNull);
    });

    test('a negative goal clears it instead of storing it', () async {
      await repository.setDailyGoalMl(2500);
      await repository.setDailyGoalMl(-100);

      expect(await repository.getDailyGoalMl(), isNull);
    });
  });

  group('quick add amounts', () {
    test('the defaults are 250, 500 and 1000 ml', () async {
      expect(await repository.getQuickAddAmountsMl(), <int>[250, 500, 1000]);
    });

    test('exactly three positive amounts can be saved', () async {
      await repository.setQuickAddAmountsMl(<int>[200, 400, 800]);

      expect(await repository.getQuickAddAmountsMl(), <int>[200, 400, 800]);
    });

    test('a wrong count or a zero is refused', () async {
      await expectLater(
        repository.setQuickAddAmountsMl(<int>[200, 400]),
        throwsArgumentError,
      );
      await expectLater(
        repository.setQuickAddAmountsMl(<int>[200, 0, 800]),
        throwsArgumentError,
      );

      expect(await repository.getQuickAddAmountsMl(), <int>[250, 500, 1000]);
    });

    test('stored values that make no sense fall back to the defaults', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'healthylife.water.quickAddMl.v1': <String>['200', 'abc', '800'],
      });
      expect(await repository.getQuickAddAmountsMl(), <int>[250, 500, 1000]);

      SharedPreferences.setMockInitialValues(<String, Object>{
        'healthylife.water.quickAddMl.v1': <String>['200', '-400', '800'],
      });
      expect(await repository.getQuickAddAmountsMl(), <int>[250, 500, 1000]);

      SharedPreferences.setMockInitialValues(<String, Object>{
        'healthylife.water.quickAddMl.v1': <String>['200', '400'],
      });
      expect(await repository.getQuickAddAmountsMl(), <int>[250, 500, 1000]);
    });
  });

  group('reminders', () {
    test('they are off and set to the default times', () async {
      expect(await repository.getRemindersEnabled(), isFalse);
      expect(await repository.getReminderTimes(), <String>[
        '09:00',
        '13:00',
        '18:00',
      ]);
    });

    test('they can be turned on and retimed', () async {
      await repository.setRemindersEnabled(true);
      await repository.setReminderTimes(<String>['08:00', '20:00']);

      expect(await repository.getRemindersEnabled(), isTrue);
      expect(await repository.getReminderTimes(), <String>['08:00', '20:00']);
    });
  });
}
