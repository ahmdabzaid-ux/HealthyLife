import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/cardio_session.dart';
import 'account_scope.dart';
import 'cardio_session_repository.dart';
import 'serial_queue.dart';
import 'storage/prefs_cache.dart';
import 'storage/retention.dart';

/// Stores cardio sessions locally on this device, per account.
///
/// Same shape as the other local stores: one JSON string under a key that ends
/// with the account id, so deleting an account deletes its cardio history with
/// everything else, and a write queue so two saves fired together cannot
/// overwrite each other.
class LocalCardioSessionRepository implements CardioSessionRepository {
  static String get _storageKey =>
      AccountScope.key('healthylife.cardio.sessions.v1');

  final SerialQueue _writeQueue = SerialQueue.shared('cardio');

  static String _cacheKey(String key) => 'cardio.sessions|$key';

  Future<SharedPreferences> get _prefs async => SharedPreferences.getInstance();

  @override
  Future<List<CardioSession>> getSessions() async {
    final key = _storageKey;
    final cacheKey = _cacheKey(key);
    final cached = PrefsCache.get<List<CardioSession>>(cacheKey);
    if (cached != null) return List<CardioSession>.of(cached);

    final prefs = await _prefs;
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) {
      PrefsCache.put(cacheKey, <CardioSession>[]);
      return <CardioSession>[];
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        PrefsCache.put(cacheKey, <CardioSession>[]);
        return <CardioSession>[];
      }
      final sessions = <CardioSession>[];
      for (final item in decoded) {
        if (item is! Map) continue;
        try {
          final session = CardioSession.fromJson(
            Map<String, dynamic>.from(item),
          );
          if (session.id.isNotEmpty) sessions.add(session);
        } catch (_) {
          // Keep the rest of the history if one entry is malformed.
        }
      }
      sessions.sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
      PrefsCache.put(cacheKey, sessions);
      return List<CardioSession>.of(sessions);
    } catch (_) {
      PrefsCache.put(cacheKey, <CardioSession>[]);
      return <CardioSession>[];
    }
  }

  Future<void> _write(List<CardioSession> sessions) async {
    final sorted = List<CardioSession>.of(sessions)
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    final kept = sorted.length > Retention.cardioSessions
        ? sorted.sublist(0, Retention.cardioSessions)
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
  Future<void> saveSession(CardioSession session) async {
    if (session.id.trim().isEmpty) {
      throw ArgumentError('Cardio session ID cannot be empty.');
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
