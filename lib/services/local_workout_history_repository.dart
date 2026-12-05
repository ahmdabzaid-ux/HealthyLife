import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/workout_session.dart';
import 'serial_queue.dart';
import 'workout_history_repository.dart';
import 'account_scope.dart';

/// Stores workout-history snapshots locally on this device.
class LocalWorkoutHistoryRepository implements WorkoutHistoryRepository {
  static String get _storageKey =>
      AccountScope.key('healthylife.workouts.sessions.v1');

  /// Every write reads the whole list, changes it and writes it back. Two
  /// writes fired close together would both read the same list and the last
  /// one would win, so writes run one at a time through this queue.
  final SerialQueue _writeQueue = SerialQueue();

  Future<SharedPreferences> get _prefs async => SharedPreferences.getInstance();

  @override
  Future<List<WorkoutSession>> getSessions() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return <WorkoutSession>[];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <WorkoutSession>[];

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
      return sessions;
    } catch (_) {
      return <WorkoutSession>[];
    }
  }

  Future<void> _write(List<WorkoutSession> sessions) async {
    final prefs = await _prefs;
    await prefs.setString(
      _storageKey,
      jsonEncode(sessions.map((session) => session.toJson()).toList()),
    );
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
