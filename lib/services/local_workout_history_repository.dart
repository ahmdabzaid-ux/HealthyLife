import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/workout_session.dart';
import 'account_scope.dart';
import 'serial_queue.dart';
import 'storage/prefs_cache.dart';
import 'storage/retention.dart';
import 'workout_history_repository.dart';

/// Stores workout-history snapshots locally on this device.
///
/// The newest [Retention.workoutSessions] sessions are kept, and the decoded
/// list is cached so repeated reads on the same screen do not re-parse it.
class LocalWorkoutHistoryRepository implements WorkoutHistoryRepository {
  static String get _storageKey =>
      AccountScope.key('healthylife.workouts.sessions.v1');

  /// Every write reads the whole list, changes it and writes it back. Two
  /// writes fired close together would both read the same list and the last
  /// one would win, so writes run one at a time through this queue. The queue is
  /// shared, because every screen builds its own repository instance.
  final SerialQueue _writeQueue = SerialQueue.shared('workouts');

  /// Shared with every other instance, because the screens each build one.
  static String _cacheKey(String key) => 'workouts.sessions|$key';

  Future<SharedPreferences> get _prefs async => SharedPreferences.getInstance();

  @override
  Future<List<WorkoutSession>> getSessions() async {
    final key = _storageKey;
    final cacheKey = _cacheKey(key);
    final cached = PrefsCache.get<List<WorkoutSession>>(cacheKey);
    if (cached != null) return List<WorkoutSession>.of(cached);

    final prefs = await _prefs;
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) {
      PrefsCache.put(cacheKey, <WorkoutSession>[]);
      return <WorkoutSession>[];
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        PrefsCache.put(cacheKey, <WorkoutSession>[]);
        return <WorkoutSession>[];
      }

      final sessions = <WorkoutSession>[];
      for (final item in decoded) {
        if (item is! Map) continue;
        try {
          final session = WorkoutSession.fromJson(
            Map<String, dynamic>.from(item),
          );
          if (session.id.isNotEmpty) sessions.add(session);
        } catch (_) {
          // Ignore a malformed item while keeping the remaining history.
        }
      }
      sessions.sort((a, b) => b.startedAt.compareTo(a.startedAt));
      PrefsCache.put(cacheKey, sessions);
      return List<WorkoutSession>.of(sessions);
    } catch (_) {
      PrefsCache.put(cacheKey, <WorkoutSession>[]);
      return <WorkoutSession>[];
    }
  }

  Future<void> _write(List<WorkoutSession> sessions) async {
    final sorted = List<WorkoutSession>.of(sessions)
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    final kept = sorted.length > Retention.workoutSessions
        ? sorted.sublist(0, Retention.workoutSessions)
        : sorted;
    final prefs = await _prefs;
    final key = _storageKey;
    await prefs.setString(
      key,
      jsonEncode(kept.map((session) => session.toJson()).toList()),
    );
    PrefsCache.put(_cacheKey(key), kept);
  }

  @override
  Future<WorkoutSession?> getSessionById(String id) async {
    final sessions = await getSessions();
    for (final session in sessions) {
      if (session.id == id) return session;
    }
    return null;
  }

  /// Inserts a new session or replaces the existing snapshot with the same ID.
  @override
  Future<void> saveSession(WorkoutSession session) async {
    if (session.id.trim().isEmpty) {
      throw ArgumentError('Workout session ID cannot be empty.');
    }
    await _writeQueue.run(() async {
      final sessions = await getSessions();
      final index = sessions.indexWhere((item) => item.id == session.id);
      if (index == -1) {
        sessions.add(session);
      } else {
        sessions[index] = session;
      }
      await _write(sessions);
    });
  }

  @override
  Future<void> deleteSession(String id) async {
    await _writeQueue.run(() async {
      final sessions = await getSessions();
      sessions.removeWhere((session) => session.id == id);
      await _write(sessions);
    });
  }
}
