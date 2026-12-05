import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/sleep_record.dart';
import 'serial_queue.dart';
import 'sleep_repository.dart';
import 'account_scope.dart';

/// Local prototype storage for Sleep records and the user's sleep goal.
///
/// Records and settings are saved on this device only. There is no automatic
/// sleep detection, sensor integration, cloud sync, or medical sleep-stage
/// analysis.
class LocalSleepRepository implements SleepRepository {
  static String get _recordsKey =>
      AccountScope.key('healthylife.sleep.records.v1');
  static String get _goalMinutesKey =>
      AccountScope.key('healthylife.sleep.goal_minutes.v1');
  static const int _defaultGoalMinutes = 8 * 60;

  final SerialQueue _queue = SerialQueue();

  Future<SharedPreferences> get _prefs async => SharedPreferences.getInstance();

  @override
  Future<List<SleepRecord>> getRecords() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_recordsKey);
    if (raw == null || raw.isEmpty) return <SleepRecord>[];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <SleepRecord>[];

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
        } catch (_) {
          // Skip an invalid individual item without hiding valid records.
        }
      }

      records.sort((a, b) => b.startAt.compareTo(a.startAt));
      return records;
    } catch (_) {
      // Invalid JSON should not crash the Sleep screen.
      return <SleepRecord>[];
    }
  }

  Future<void> _saveRecords(List<SleepRecord> records) async {
    final prefs = await _prefs;
    await prefs.setString(
      _recordsKey,
      jsonEncode(records.map((record) => record.toJson()).toList()),
    );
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
    if (savedGoal == null || savedGoal < 1 || savedGoal > 24 * 60) {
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
    if (minutes < 60 || minutes > 24 * 60) {
      throw ArgumentError('Sleep goal must be between 1 and 24 hours.');
    }
    final prefs = await _prefs;
    await prefs.setInt(_goalMinutesKey, minutes);
  }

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
