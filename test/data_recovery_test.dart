import 'package:flutter_test/flutter_test.dart';
import 'package:healthylife/services/local_water_repository.dart';
import 'package:healthylife/services/storage/data_integrity.dart';
import 'package:healthylife/services/storage/prefs_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:healthylife/services/storage/secure_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PrefsCache.clear();
    DataIntegrity.instance = DataIntegrity();
  });

  /// The live key the repository keeps its entries under, found by looking at
  /// what the write actually left in the preferences.
  Future<String> entriesKey() async {
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getKeys().firstWhere(
      (candidate) =>
          candidate.contains('water.entries') && !candidate.endsWith('.bak'),
    );
    return key;
  }

  Future<LocalWaterRepository> repositoryWithTwoEntries() async {
    final repo = LocalWaterRepository();
    await repo.addEntry(
      amountMl: 250,
      dateTime: DateTime.now().subtract(const Duration(minutes: 5)),
    );
    await repo.addEntry(amountMl: 500, dateTime: DateTime.now());
    return repo;
  }

  test('a corrupted store falls back to the last good copy', () async {
    final repo = await repositoryWithTwoEntries();
    final prefs = await SharedPreferences.getInstance();
    final key = await entriesKey();
    expect(prefs.getString('$key.bak'), isNotNull);

    await prefs.setString(key, '{"broken": ');
    PrefsCache.clear();

    final entries = await repo.getEntries();

    expect(entries, isNotEmpty, reason: 'the backup still has the entries');
    expect(DataIntegrity.instance.hasPending, isFalse);
    expect(DataIntegrity.instance.history.single.recovered, isTrue);
  });

  test(
    'data that cannot be recovered empties the list and tells the user',
    () async {
      final repo = await repositoryWithTwoEntries();
      final prefs = await SharedPreferences.getInstance();
      final key = await entriesKey();

      await prefs.setString(key, 'not json');
      await prefs.setString('$key.bak', 'also not json');
      PrefsCache.clear();

      final entries = await repo.getEntries();

      expect(entries, isEmpty);
      expect(DataIntegrity.instance.hasPending, isTrue);
      expect(DataIntegrity.instance.next?.area, 'المياه');
    },
  );

  test('an empty stored value is read as no data', () async {
    final repo = LocalWaterRepository();
    await repo.addEntry(amountMl: 200, dateTime: DateTime.now());
    final prefs = await SharedPreferences.getInstance();
    final key = await entriesKey();

    await prefs.setString(key, '');
    PrefsCache.clear();

    final entries = await repo.getEntries();

    expect(entries, isEmpty);
    expect(DataIntegrity.instance.hasPending, isFalse);
  });

  test('a healthy store keeps every entry', () async {
    final repo = await repositoryWithTwoEntries();

    final entries = await repo.getEntries();

    expect(entries.length, 2);
    expect(DataIntegrity.instance.history, isEmpty);
  });
}
