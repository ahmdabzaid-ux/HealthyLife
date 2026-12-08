import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/water_entry.dart';
import 'account_scope.dart';
import 'profile_data_store.dart';
import 'profile_targets.dart';
import 'serial_queue.dart';
import 'storage/prefs_cache.dart';
import 'storage/safe_json_store.dart';
import 'storage/retention.dart';
import 'water_repository.dart';
import 'app_feedback.dart';

/// Local prototype storage. All amounts are stored canonically in millilitres.
/// Reminder preferences are stored here; scheduling them is ReminderCoordinator's
/// job, so this class stays a plain data store.
///
/// The goal is stored as history (see [WaterGoal]) so that changing it today
/// does not change what the app shows for last week. Entries older than
/// [Retention.dailyLogs] are dropped when the store is written, and the decoded
/// list is kept in memory so repeated reads do not re-parse the whole JSON.
class LocalWaterRepository implements WaterRepository {
  static String get _entriesKey =>
      AccountScope.key('healthylife.water.entries.v1');
  static String get _goalsKey => AccountScope.key('healthylife.water.goals.v1');

  /// Single goal written by older builds, migrated on first read.
  static String get _legacyGoalKey =>
      AccountScope.key('healthylife.water.goalMl.v1');
  static String get _quickAddKey =>
      AccountScope.key('healthylife.water.quickAddMl.v1');
  static String get _remindersEnabledKey =>
      AccountScope.key('healthylife.water.remindersEnabled.v1');
  static String get _reminderTimesKey =>
      AccountScope.key('healthylife.water.reminderTimes.v1');

  /// Serializes writes so two quick taps cannot overwrite each other's entry.
  /// Shared, because every screen builds its own repository instance.
  final SerialQueue _queue = SerialQueue.shared('water');

  /// Shared with every other instance, because the screens each build one.
  static String _entriesCacheKey(String key) => 'water.entries|$key';
  static String _goalsCacheKey(String key) => 'water.goals|$key';

  Future<SharedPreferences> get _prefs async => SharedPreferences.getInstance();

  SafeJsonStore? _safe;
  Future<SafeJsonStore> get _safeStore async =>
      _safe ??= SafeJsonStore(backend: SharedPrefsBackend(await _prefs));

  @override
  Future<List<WaterEntry>> getEntries() async {
    final key = _entriesKey;
    final cacheKey = _entriesCacheKey(key);
    final cached = PrefsCache.get<List<WaterEntry>>(cacheKey);
    if (cached != null) return List<WaterEntry>.of(cached);

    final safe = await _safeStore;
    final decoded = await safe.readList(key, area: 'المياه');
    if (decoded == null) {
      PrefsCache.put(cacheKey, <WaterEntry>[]);
      return <WaterEntry>[];
    }

    final entries = <WaterEntry>[];
    for (final item in decoded) {
      if (item is! Map) continue;
      try {
        entries.add(WaterEntry.fromJson(Map<String, dynamic>.from(item)));
      } catch (error) {
        AppLog.warn('lib/services/local_water_repository.dart', error);
        // Skip one unreadable entry instead of hiding the rest.
      }
    }
    entries.sort((a, b) => b.dateTime.compareTo(a.dateTime));
    PrefsCache.put(cacheKey, entries);
    return List<WaterEntry>.of(entries);
  }

  Future<void> _saveEntries(List<WaterEntry> entries) async {
    final kept =
        entries
            .where((entry) => Retention.keepsDailyLog(entry.dateTime))
            .toList()
          ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
    final safe = await _safeStore;
    final key = _entriesKey;
    await safe.write(
      key,
      jsonEncode(kept.map((entry) => entry.toJson()).toList()),
      area: 'المياه',
    );
    PrefsCache.put(_entriesCacheKey(key), kept);
  }

  @override
  Future<int?> getDailyGoalMl() => getDailyGoalMlFor(DateTime.now());

  @override
  Future<int?> getDailyGoalMlFor(DateTime date) async {
    final goals = await _readGoals();
    final stored = WaterGoal.effectiveFor(goals, date);
    if (stored != null) return stored;
    // No goal was ever saved: derive one from the onboarding body weight so the
    // screen shows a target instead of an empty state.
    return ProfileTargets.waterGoalMl(await ProfileDataStore.load());
  }

  @override
  Future<void> setDailyGoalMl(int? goalMl, {DateTime? effectiveFrom}) =>
      _queue.run(() async {
        final prefs = await _prefs;
        if (goalMl == null || goalMl <= 0) {
          await prefs.remove(_goalsKey);
          await prefs.remove(_legacyGoalKey);
          PrefsCache.put(_goalsCacheKey(_goalsKey), <WaterGoal>[]);
          return;
        }

        final from = effectiveFrom ?? DateTime.now();
        final goals =
            (await _readGoals())
                .where((goal) => goal.dayKey != waterDayKey(from))
                .toList()
              ..add(WaterGoal(effectiveFrom: from, goalMl: goalMl))
              ..sort((a, b) => a.effectiveFrom.compareTo(b.effectiveFrom));
        await _writeGoals(goals);
        await prefs.remove(_legacyGoalKey);
      });

  /// Goals in force over time, oldest first.
  Future<List<WaterGoal>> _readGoals() async {
    final key = _goalsKey;
    final cacheKey = _goalsCacheKey(key);
    final cached = PrefsCache.get<List<WaterGoal>>(cacheKey);
    if (cached != null) return List<WaterGoal>.of(cached);

    final prefs = await _prefs;
    final safe = await _safeStore;
    final goals = <WaterGoal>[];
    final decoded = await safe.readList(key, area: 'هدف المياه');
    if (decoded != null) {
      for (final item in decoded) {
        if (item is! Map) continue;
        try {
          goals.add(WaterGoal.fromJson(Map<String, dynamic>.from(item)));
        } catch (error) {
          AppLog.warn('lib/services/local_water_repository.dart', error);
          // Skip one unreadable goal instead of losing the rest.
        }
      }
    }

    // A single goal written before goals had a start date applies to every day.
    final legacy = prefs.getInt(_legacyGoalKey);
    if (goals.isEmpty && legacy != null && legacy > 0) {
      goals.add(WaterGoal(effectiveFrom: DateTime(2000), goalMl: legacy));
    }

    goals.sort((a, b) => a.effectiveFrom.compareTo(b.effectiveFrom));
    PrefsCache.put(cacheKey, goals);
    return List<WaterGoal>.of(goals);
  }

  Future<void> _writeGoals(List<WaterGoal> goals) async {
    final safe = await _safeStore;
    final key = _goalsKey;
    await safe.write(
      key,
      jsonEncode(goals.map((goal) => goal.toJson()).toList()),
      area: 'هدف المياه',
    );
    PrefsCache.put(_goalsCacheKey(key), goals);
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
    if (amountMl <= 0) {
      throw ArgumentError.value(amountMl, 'amountMl', 'Must be positive.');
    }
    final entries = await getEntries();
    final entry = WaterEntry(
      id: '${DateTime.now().microsecondsSinceEpoch}-$amountMl',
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
    } catch (error) {
      AppLog.warn('lib/services/local_water_repository.dart', error);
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
