import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/sleep_record.dart';
import 'account_scope.dart';
import 'serial_queue.dart';
import 'sleep_repository.dart';
import 'storage/prefs_cache.dart';
import 'storage/safe_json_store.dart';
import 'storage/retention.dart';
import 'app_feedback.dart';

/// Local prototype storage for Sleep records and the user's sleep goal.
///
/// Records and settings are saved on this device only. There is no automatic
/// sleep detection, sensor integration, cloud sync, or medical sleep-stage
/// analysis.
///
/// Records older than [Retention.dailyLogs] are dropped when the store is
/// written, and the decoded list is cached so a screen that reads twice does
/// not parse the JSON twice.
class LocalSleepRepository implements SleepRepository {
  static String get _recordsKey =>
      AccountScope.key('healthylife.sleep.records.v1');
  static String get _goalMinutesKey =>
      AccountScope.key('healthylife.sleep.goal_minutes.v1');
  static const int _defaultGoalMinutes = 8 * 60;

  /// Shared, because every screen builds its own repository instance.
  final SerialQueue _queue = SerialQueue.shared('sleep');

  /// Shared with every other instance, because the screens each build one.
  static String _cacheKey(String key) => 'sleep.records|$key';

  Future<SharedPreferences> get _prefs async => SharedPreferences.getInstance();

  SafeJsonStore? _safe;
  Future<SafeJsonStore> get _safeStore async =>
      _safe ??= SafeJsonStore(backend: SharedPrefsBackend(await _prefs));

  @override
  Future<List<SleepRecord>> getRecords() async {
    final key = _recordsKey;
    final cacheKey = _cacheKey(key);
    final cached = PrefsCache.get<List<SleepRecord>>(cacheKey);
    if (cached != null) return List<SleepRecord>.of(cached);

    final safe = await _safeStore;
    final decoded = await safe.readList(key, area: 'النوم');
    if (decoded == null) {
      PrefsCache.put(cacheKey, <SleepRecord>[]);
      return <SleepRecord>[];
    }

    {
      final records = <SleepRecord>[];
      for (final item in decoded) {
        if (item is! Map) continue;
        try {
          final record = SleepRecord.fromJson(Map<String, dynamic>.from(item));
          if (record.id.isNotEmpty &&
              record.wakeUpAt.isAfter(record.startAt) &&
              record.durationMinutes <= 24 * 60) {
            records.add(record);
          }
        } catch (error) {
          AppLog.warn('lib/services/local_sleep_repository.dart', error);
          // Skip an invalid individual item without hiding valid records.
        }
      }

      records.sort((a, b) => b.startAt.compareTo(a.startAt));
      PrefsCache.put(cacheKey, records);
      return List<SleepRecord>.of(records);
    }
  }

  Future<void> _saveRecords(List<SleepRecord> records) async {
    final kept =
        records
            .where((record) => Retention.keepsDailyLog(record.wakeUpAt))
            .toList()
          ..sort((a, b) => b.startAt.compareTo(a.startAt));
    final safe = await _safeStore;
    final key = _recordsKey;
    await safe.write(
      key,
      jsonEncode(kept.map((record) => record.toJson()).toList()),
      area: 'النوم',
    );
    PrefsCache.put(_cacheKey(key), kept);
  }

  @override
  Future<List<SleepRecord>> getRecordsForDate(DateTime sleepDate) async {
    final date = sleepDateOnly(sleepDate);
    final records = await getRecords();
    return records
        .where(
          (record) =>
              record.wakeUpAt.year == date.year &&
              record.wakeUpAt.month == date.month &&
              record.wakeUpAt.day == date.day,
        )
        .toList();
  }

  @override
  Future<SleepRecord?> getRecordById(String id) async {
    final records = await getRecords();
    for (final record in records) {
      if (record.id == id) return record;
    }
    return null;
  }

  @override
  Future<SleepRecord> addRecord({
    required DateTime startAt,
    required DateTime wakeUpAt,
    required SleepQuality quality,
    required String notes,
  }) async {
    _validateTimes(startAt, wakeUpAt);
    return _queue.run(() async {
      final records = await getRecords();
      final now = DateTime.now();
      final record = SleepRecord(
        id: '${now.microsecondsSinceEpoch}',
        startAt: startAt,
        wakeUpAt: wakeUpAt,
        quality: quality,
        notes: notes.trim(),
        createdAt: now,
        updatedAt: now,
      );
      records.add(record);
      await _saveRecords(records);
      return record;
    });
  }

  @override
  Future<void> updateRecord(SleepRecord record) async {
    _validateTimes(record.startAt, record.wakeUpAt);
    await _queue.run(() async {
      final records = await getRecords();
      final index = records.indexWhere((item) => item.id == record.id);
      if (index == -1) throw StateError('Sleep record was not found.');

      records[index] = SleepRecord(
        id: record.id,
        startAt: record.startAt,
        wakeUpAt: record.wakeUpAt,
        quality: record.quality,
        notes: record.notes.trim(),
        createdAt: record.createdAt,
        updatedAt: DateTime.now(),
      );
      await _saveRecords(records);
    });
  }

  @override
  Future<void> deleteRecord(String id) async {
    await _queue.run(() async {
      final records = await getRecords();
      records.removeWhere((record) => record.id == id);
      await _saveRecords(records);
    });
  }

  @override
  Future<int> getSleepGoalMinutes() async {
    final prefs = await _prefs;
    final savedGoal = prefs.getInt(_goalMinutesKey);
    // The same window [saveSleepGoalMinutes] enforces, so a stored value can
    // never be one the app refuses to save again.
    if (savedGoal == null ||
        savedGoal < _minGoalMinutes ||
        savedGoal > _maxGoalMinutes) {
      return _defaultGoalMinutes;
    }
    return savedGoal;
  }

  @override
  Future<bool> hasCustomSleepGoal() async {
    final prefs = await _prefs;
    return prefs.containsKey(_goalMinutesKey);
  }

  @override
  Future<void> saveSleepGoalMinutes(int minutes) async {
    if (minutes < _minGoalMinutes || minutes > _maxGoalMinutes) {
      throw ArgumentError('Sleep goal must be between 1 and 24 hours.');
    }
    final prefs = await _prefs;
    await prefs.setInt(_goalMinutesKey, minutes);
  }

  static const int _minGoalMinutes = 60;
  static const int _maxGoalMinutes = 24 * 60;

  void _validateTimes(DateTime startAt, DateTime wakeUpAt) {
    if (!wakeUpAt.isAfter(startAt)) {
      throw ArgumentError('Wake-up time must be after bedtime.');
    }
    if (wakeUpAt.isAfter(DateTime.now())) {
      throw ArgumentError('Wake-up time cannot be in the future.');
    }
    final duration = sleepWallClockMinutes(startAt, wakeUpAt);
    if (duration <= 0 || duration > 24 * 60) {
      throw ArgumentError(
        'Sleep duration must be between 1 minute and 24 hours.',
      );
    }
  }
}
