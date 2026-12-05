import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/water_entry.dart';
import 'serial_queue.dart';
import 'water_repository.dart';
import 'account_scope.dart';

/// Local prototype storage. All amounts are stored canonically in millilitres.
/// Reminder preferences are stored here, but this class does not schedule OS
/// notifications. Add a notification service when that feature is implemented.
class LocalWaterRepository implements WaterRepository {
  static String get _entriesKey =>
      AccountScope.key('healthylife.water.entries.v1');
  static String get _goalKey => AccountScope.key('healthylife.water.goalMl.v1');
  static String get _quickAddKey =>
      AccountScope.key('healthylife.water.quickAddMl.v1');
  static String get _remindersEnabledKey =>
      AccountScope.key('healthylife.water.remindersEnabled.v1');
  static String get _reminderTimesKey =>
      AccountScope.key('healthylife.water.reminderTimes.v1');

  /// Serializes writes so two quick taps cannot overwrite each other's entry.
  final SerialQueue _queue = SerialQueue();

  Future<SharedPreferences> get _prefs async => SharedPreferences.getInstance();

  @override
  Future<List<WaterEntry>> getEntries() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_entriesKey);
    if (raw == null || raw.isEmpty) return <WaterEntry>[];

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map(
            (item) =>
                WaterEntry.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList()
        ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
    } catch (_) {
      // Corrupted local data should not crash the Water screen.
      return <WaterEntry>[];
    }
  }

  Future<void> _saveEntries(List<WaterEntry> entries) async {
    final prefs = await _prefs;
    await prefs.setString(
      _entriesKey,
      jsonEncode(entries.map((entry) => entry.toJson()).toList()),
    );
  }

  @override
  Future<int?> getDailyGoalMl() async {
    final prefs = await _prefs;
    return prefs.getInt(_goalKey);
  }

  @override
  Future<void> setDailyGoalMl(int? goalMl) async {
    final prefs = await _prefs;
    if (goalMl == null || goalMl <= 0) {
      await prefs.remove(_goalKey);
    } else {
      await prefs.setInt(_goalKey, goalMl);
    }
  }

  @override
  Future<WaterEntry> addEntry({
    required int amountMl,
    required DateTime dateTime,
  }) => _queue.run(() => _addEntry(amountMl: amountMl, dateTime: dateTime));

  Future<WaterEntry> _addEntry({
    required int amountMl,
    required DateTime dateTime,
  }) async {
    if (amountMl <= 0)
      throw ArgumentError.value(amountMl, 'amountMl', 'Must be positive.');
    final entries = await getEntries();
    final entry = WaterEntry(
      id: '${DateTime.now().microsecondsSinceEpoch}-${amountMl}',
      amountMl: amountMl,
      dateTime: dateTime,
    );
    entries.add(entry);
    await _saveEntries(entries);
    return entry;
  }

  @override
  Future<void> updateEntry(WaterEntry entry) =>
      _queue.run(() => _updateEntry(entry));

  Future<void> _updateEntry(WaterEntry entry) async {
    final entries = await getEntries();
    final index = entries.indexWhere((item) => item.id == entry.id);
    if (index == -1) throw StateError('Water entry was not found.');
    entries[index] = entry;
    await _saveEntries(entries);
  }

  @override
  Future<void> deleteEntry(String id) => _queue.run(() => _deleteEntry(id));

  Future<void> _deleteEntry(String id) async {
    final entries = await getEntries();
    entries.removeWhere((entry) => entry.id == id);
    await _saveEntries(entries);
  }

  @override
  Future<List<int>> getQuickAddAmountsMl() async {
    final prefs = await _prefs;
    final stored = prefs.getStringList(_quickAddKey);
    if (stored == null || stored.length != 3) return <int>[250, 500, 1000];
    try {
      final parsed = stored.map(int.parse).toList();
      if (parsed.any((value) => value <= 0)) return <int>[250, 500, 1000];
      return parsed;
    } catch (_) {
      return <int>[250, 500, 1000];
    }
  }

  @override
  Future<void> setQuickAddAmountsMl(List<int> amountsMl) =>
      _queue.run(() => _setQuickAddAmountsMl(amountsMl));

  Future<void> _setQuickAddAmountsMl(List<int> amountsMl) async {
    if (amountsMl.length != 3 || amountsMl.any((value) => value <= 0)) {
      throw ArgumentError(
        'Exactly three positive quick-add amounts are required.',
      );
    }
    final prefs = await _prefs;
    await prefs.setStringList(
      _quickAddKey,
      amountsMl.map((value) => '$value').toList(),
    );
  }

  @override
  Future<bool> getRemindersEnabled() async {
    final prefs = await _prefs;
    return prefs.getBool(_remindersEnabledKey) ?? false;
  }

  @override
  Future<void> setRemindersEnabled(bool enabled) async {
    final prefs = await _prefs;
    await prefs.setBool(_remindersEnabledKey, enabled);
  }

  @override
  Future<List<String>> getReminderTimes() async {
    final prefs = await _prefs;
    return prefs.getStringList(_reminderTimesKey) ??
        <String>['09:00', '13:00', '18:00'];
  }

  @override
  Future<void> setReminderTimes(List<String> times) async {
    final prefs = await _prefs;
    await prefs.setStringList(_reminderTimesKey, times);
  }
}
