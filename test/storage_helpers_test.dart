import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:healthylife/services/storage/retention.dart';
import 'package:healthylife/services/storage/secure_store.dart';

/// The small storage helpers: the in-memory secure store, the preferences
/// cache and the retention window.
void main() {
  group('the secure store', () {
    test('a value written can be read back', () async {
      final SecureStore store = InMemorySecureStore();

      await store.write('token', 'abc');
      expect(await store.read('token'), 'abc');
    });

    test('a missing key reads as null', () async {
      final SecureStore store = InMemorySecureStore();

      expect(await store.read('nope'), isNull);
    });

    test('a deleted key reads as null', () async {
      final SecureStore store = InMemorySecureStore();

      await store.write('token', 'abc');
      await store.delete('token');

      expect(await store.read('token'), isNull);
    });

    test('writing twice keeps the last value', () async {
      final SecureStore store = InMemorySecureStore();

      await store.write('token', 'first');
      await store.write('token', 'second');

      expect(await store.read('token'), 'second');
    });

    test('the default store is the platform one', () {
      expect(SecureStore.instance, isA<PlatformSecureStore>());
    });
  });

  group('the preferences cache', () {
    setUp(PrefsCache.clear);

    test('a value put in the cache comes back', () {
      PrefsCache.put('k', 3);

      expect(PrefsCache.get<int>('k'), 3);
    });

    test('a missing key is null', () {
      expect(PrefsCache.get<String>('missing'), isNull);
    });

    test('a value of the wrong type is null, not a crash', () {
      PrefsCache.put('k', 'text');

      expect(PrefsCache.get<int>('k'), isNull);
    });

    test('invalidating one key leaves the others', () {
      PrefsCache.put('a', 1);
      PrefsCache.put('b', 2);

      PrefsCache.invalidate('a');

      expect(PrefsCache.get<int>('a'), isNull);
      expect(PrefsCache.get<int>('b'), 2);
    });

    test('invalidating a prefix drops the keys that start with it', () {
      PrefsCache.put('water.today', 1);
      PrefsCache.put('water.yesterday', 2);
      PrefsCache.put('sleep.today', 3);

      PrefsCache.invalidatePrefix('water.');

      expect(PrefsCache.get<int>('water.today'), isNull);
      expect(PrefsCache.get<int>('water.yesterday'), isNull);
      expect(PrefsCache.get<int>('sleep.today'), 3);
    });

    test('clear drops everything', () {
      PrefsCache.put('a', 1);

      PrefsCache.clear();

      expect(PrefsCache.get<int>('a'), isNull);
    });
  });

  group('the retention window', () {
    test('a recent day is kept', () {
      final DateTime now = DateTime(2026, 12, 11);

      expect(Retention.keepsDailyLog(DateTime(2026, 12, 10), now: now), isTrue);
    });

    test('a day older than the window is dropped', () {
      final DateTime now = DateTime(2026, 12, 11);
      final DateTime tooOld = now.subtract(Retention.dailyLogs).subtract(
        const Duration(days: 1),
      );

      expect(Retention.keepsDailyLog(tooOld, now: now), isFalse);
    });

    test('the window is two years for daily logs and 500 for history', () {
      expect(Retention.dailyLogs, const Duration(days: 730));
      expect(Retention.workoutSessions, 500);
      expect(Retention.cardioSessions, 500);
    });
  });
}
