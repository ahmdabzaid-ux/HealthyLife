import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/weight_entry.dart';
import 'account_scope.dart';
import 'profile_data_store.dart';
import 'serial_queue.dart';
import 'storage/safe_json_store.dart';
import 'weight_repository.dart';
import 'app_feedback.dart';

/// Weight measurements on this device, scoped to the signed-in account.
///
/// Every write reads the whole list, changes it and writes it back, so the
/// writes run one at a time through [SerialQueue]; a fast double tap cannot
/// make one entry overwrite another.
class LocalWeightRepository implements WeightRepository {
  static String get _entriesKey =>
      AccountScope.key('healthylife.weight.entries.v1');
  static String get _targetKey =>
      AccountScope.key('healthylife.weight.targetKg.v1');

  final SerialQueue _queue = SerialQueue();

  Future<SharedPreferences> get _prefs async => SharedPreferences.getInstance();

  SafeJsonStore? _safe;
  Future<SafeJsonStore> get _safeStore async =>
      _safe ??= SafeJsonStore(backend: SharedPrefsBackend(await _prefs));

  @override
  Future<List<WeightEntry>> getEntries() async {
    final safe = await _safeStore;
    final decoded = await safe.readList(_entriesKey, area: 'الوزن');
    if (decoded == null) return <WeightEntry>[];

    {
      final entries = <WeightEntry>[];
      for (final item in decoded) {
        if (item is! Map) continue;
        try {
          final entry = WeightEntry.fromJson(Map<String, dynamic>.from(item));
          if (entry.id.isNotEmpty && entry.weightKg > 0) entries.add(entry);
        } catch (error) {
          AppLog.warn('lib/services/local_weight_repository.dart', error);
          // Skip one malformed record but keep the rest of the history.
        }
      }
      entries.sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
      return entries;
    }
  }

  Future<void> _save(List<WeightEntry> entries) async {
    final safe = await _safeStore;
    await safe.write(
      _entriesKey,
      jsonEncode(entries.map((entry) => entry.toJson()).toList()),
      area: 'الوزن',
    );
  }

  @override
  Future<WeightEntry> addEntry({
    required double weightKg,
    required DateTime recordedAt,
  }) => _queue.run(() async {
    _checkWeight(weightKg);
    final now = DateTime.now();
    final entry = WeightEntry(
      id: 'weight-${now.microsecondsSinceEpoch}',
      weightKg: double.parse(weightKg.toStringAsFixed(1)),
      recordedAt: recordedAt,
      createdAt: now,
      updatedAt: now,
    );
    final entries = await getEntries();
    entries.add(entry);
    await _save(entries);
    return entry;
  });

  @override
  Future<void> updateEntry(WeightEntry entry) => _queue.run(() async {
    _checkWeight(entry.weightKg);
    final entries = await getEntries();
    final index = entries.indexWhere((item) => item.id == entry.id);
    if (index == -1) throw StateError('Weight entry was not found.');
    entries[index] = entry.copyWith(updatedAt: DateTime.now());
    await _save(entries);
  });

  @override
  Future<void> deleteEntry(String id) => _queue.run(() async {
    final entries = await getEntries();
    entries.removeWhere((entry) => entry.id == id);
    await _save(entries);
  });

  @override
  Future<double?> getTargetWeightKg() async {
    final prefs = await _prefs;
    final value = prefs.getDouble(_targetKey);
    if (value != null && value > 0) return value;
    // No target set on this screen: use the onboarding goal weight instead.
    final target = (await ProfileDataStore.load()).targetWeightKg;
    if (target == null || target <= 0) return null;
    return target;
  }

  @override
  Future<void> setTargetWeightKg(double? targetKg) async {
    final prefs = await _prefs;
    if (targetKg == null) {
      await prefs.remove(_targetKey);
      return;
    }
    _checkWeight(targetKg);
    await prefs.setDouble(
      _targetKey,
      double.parse(targetKg.toStringAsFixed(1)),
    );
  }

  void _checkWeight(double weightKg) {
    if (weightKg.isNaN || weightKg < weightMinKg || weightKg > weightMaxKg) {
      throw ArgumentError.value(
        weightKg,
        'weightKg',
        'A weight must be between $weightMinKg and $weightMaxKg kg.',
      );
    }
  }
}
