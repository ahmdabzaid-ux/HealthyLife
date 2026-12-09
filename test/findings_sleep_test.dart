import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/models/sleep_record.dart';
import 'package:healthylife/services/account_scope.dart';
import 'package:healthylife/services/local_sleep_repository.dart';
import 'package:healthylife/services/storage/secure_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    AccountScope.set(null);
  });

  tearDown(() => AccountScope.set(null));

  group('getRecordsForDate follows the night, not the morning', () {
    test('a session that starts at 23:00 belongs to the day it started', () async {
      final repository = LocalSleepRepository();
      final record = await repository.addRecord(
        startAt: DateTime(2026, 12, 8, 23, 0),
        wakeUpAt: DateTime(2026, 12, 9, 7, 0),
        quality: SleepQuality.good,
        notes: '',
      );

      expect(record.sleepDate, DateTime(2026, 12, 8));

      final onBedtimeDay = await repository.getRecordsForDate(
        DateTime(2026, 12, 8),
      );
      expect(onBedtimeDay.map((item) => item.id), <String>[record.id]);

      final onWakeDay = await repository.getRecordsForDate(DateTime(2026, 12, 9));
      expect(onWakeDay, isEmpty);
    });

    test('a session inside one calendar day stays on that day', () async {
      final repository = LocalSleepRepository();
      final record = await repository.addRecord(
        startAt: DateTime(2026, 12, 7, 1, 0),
        wakeUpAt: DateTime(2026, 12, 7, 8, 0),
        quality: SleepQuality.fair,
        notes: '',
      );

      final sameDay = await repository.getRecordsForDate(DateTime(2026, 12, 7, 15));
      expect(sameDay.map((item) => item.id), <String>[record.id]);
    });
  });
}
