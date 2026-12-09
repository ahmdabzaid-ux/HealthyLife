import 'package:flutter_test/flutter_test.dart';

import 'package:healthylife/services/storage/secure_store.dart';
import 'package:healthylife/services/storage/data_integrity.dart';
import 'package:healthylife/services/storage/safe_json_store.dart';

/// An in-memory stand-in for SharedPreferences that can be made to fail.
class _MemoryBackend implements PrefsBackend {
  _MemoryBackend([Map<String, String>? values])
    : _values = <String, String>{...?values};

  final Map<String, String> _values;
  bool failWrites = false;

  @override
  String? getString(String key) => _values[key];

  @override
  Future<bool> setString(String key, String value) async {
    if (failWrites) return false;
    _values[key] = value;
    return true;
  }

  @override
  Future<bool> remove(String key) async {
    _values.remove(key);
    return true;
  }

  Map<String, String> get values => _values;
}

List<Object?> _asList(Object? decoded) {
  if (decoded is! List) throw const FormatException('not a list');
  return decoded;
}

void main() {
  const String key = 'healthylife.test.entries.v1';
  late DataIntegrity integrity;

  setUp(() {
    SecureStore.instance = InMemorySecureStore();
    integrity = DataIntegrity();
  });

  SafeJsonStore store(_MemoryBackend backend) =>
      SafeJsonStore(backend: backend, integrity: integrity);

  test('a healthy value is read as it was written', () async {
    final backend = _MemoryBackend(<String, String>{key: '["a","b"]'});

    final value = await store(backend)
        .read<List<Object?>>(key, area: 'الاختبار', build: _asList);

    expect(value, <Object?>['a', 'b']);
    expect(integrity.hasPending, isFalse);
    expect(integrity.history, isEmpty);
  });

  test('no value at all is normal and says nothing to the user', () async {
    final backend = _MemoryBackend();

    final value = await store(backend)
        .read<List<Object?>>(key, area: 'الاختبار', build: _asList);

    expect(value, isNull);
    expect(integrity.hasPending, isFalse);
    expect(integrity.history, isEmpty);
  });

  test('an empty value is treated as no data', () async {
    final backend = _MemoryBackend(<String, String>{key: ''});

    final value = await store(backend)
        .read<List<Object?>>(key, area: 'الاختبار', build: _asList);

    expect(value, isNull);
    expect(integrity.hasPending, isFalse);
  });

  test('a corrupt value is replaced by the last good copy', () async {
    final backend = _MemoryBackend(<String, String>{
      key: 'not json at all',
      SafeJsonStore.backupKey(key): '["kept"]',
    });

    final value = await store(backend)
        .read<List<Object?>>(key, area: 'الاختبار', build: _asList);

    expect(value, <Object?>['kept']);
    expect(backend.values[key], '["kept"]');
    expect(integrity.hasPending, isFalse, reason: 'nothing was lost');
    expect(integrity.history.single.recovered, isTrue);
  });

  test('a truncated value is replaced by the last good copy', () async {
    final backend = _MemoryBackend(<String, String>{
      key: '["a","b",',
      SafeJsonStore.backupKey(key): '["a","b"]',
    });

    final value = await store(backend)
        .read<List<Object?>>(key, area: 'الاختبار', build: _asList);

    expect(value, <Object?>['a', 'b']);
    expect(integrity.hasPending, isFalse);
  });

  test('data that cannot be recovered is reported to the user', () async {
    final backend = _MemoryBackend(<String, String>{
      key: '{oops',
      SafeJsonStore.backupKey(key): 'also broken',
    });

    final value = await store(backend)
        .read<List<Object?>>(key, area: 'المياه', build: _asList);

    expect(value, isNull);
    expect(integrity.hasPending, isTrue);
    expect(integrity.next?.area, 'المياه');
    expect(integrity.next?.recovered, isFalse);

    integrity.dismiss();
    expect(integrity.hasPending, isFalse);
  });

  test('a write keeps the previous value as the backup', () async {
    final backend = _MemoryBackend(<String, String>{key: '["old"]'});
    final safe = store(backend);

    await safe.write(key, '["new"]', area: 'الاختبار');

    expect(backend.values[key], '["new"]');
    expect(backend.values[SafeJsonStore.backupKey(key)], '["old"]');
    expect(backend.values.containsKey(SafeJsonStore.stagingKey(key)), isFalse);
  });

  test(
    'a write that stopped before promoting is finished on the next read',
    () async {
      final backend = _MemoryBackend(<String, String>{
        SafeJsonStore.stagingKey(key): '["staged"]',
      });

      final value = await store(backend)
          .read<List<Object?>>(key, area: 'الاختبار', build: _asList);

      expect(value, <Object?>['staged']);
      expect(backend.values[key], '["staged"]');
      expect(integrity.hasPending, isFalse);
    },
  );

  test('a failed write tells the user and throws', () async {
    final backend = _MemoryBackend(<String, String>{key: '["old"]'})
      ..failWrites = true;

    await expectLater(
      store(backend).write(key, '["new"]', area: 'النوم'),
      throwsA(isA<StateError>()),
    );

    expect(backend.values[key], '["old"]');
    expect(integrity.hasPending, isTrue);
    expect(integrity.next?.area, 'النوم');
  });

  test('deleting a value clears the backup and the staging copy', () async {
    final backend = _MemoryBackend(<String, String>{
      key: '["a"]',
      SafeJsonStore.backupKey(key): '["b"]',
      SafeJsonStore.stagingKey(key): '["c"]',
    });

    await store(backend).delete(key);

    expect(backend.values, isEmpty);
  });
}
