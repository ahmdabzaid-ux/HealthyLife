import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/cardio_session.dart';
import 'account_scope.dart';
import 'cardio_session_repository.dart';
import 'serial_queue.dart';
import 'storage/prefs_cache.dart';
import 'storage/safe_json_store.dart';
import 'storage/retention.dart';
import 'app_feedback.dart';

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

  SafeJsonStore? _safe;
  Future<SafeJsonStore> get _safeStore async =>
      _safe ??= SafeJsonStore(backend: SharedPrefsBackend(await _prefs));

  @override
  Future<List<CardioSession>> getSessions() async {
    final key = _storageKey;
    final cacheKey = _cacheKey(key);
    final cached = PrefsCache.get<List<CardioSession>>(cacheKey);
    if (cached != null) return List<CardioSession>.of(cached);

    final safe = await _safeStore;
    final decoded = await safe.readList(key, area: 'سجل الكارديو');
    if (decoded == null) {
      PrefsCache.put(cacheKey, <CardioSession>[]);
      return <CardioSession>[];
    }

    {
      final sessions = <CardioSession>[];
      for (final item in decoded) {
        if (item is! Map) continue;
        try {
          final session = CardioSession.fromJson(
            Map<String, dynamic>.from(item),
          );
          if (session.id.isNotEmpty) sessions.add(session);
        } catch (error) {
          AppLog.warn(
            'lib/services/local_cardio_session_repository.dart',
            error,
          );
          // Keep the rest of the history if one entry is malformed.
        }
      }
      sessions.sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
      PrefsCache.put(cacheKey, sessions);
      return List<CardioSession>.of(sessions);
    }
  }

  Future<void> _write(List<CardioSession> sessions) async {
    final sorted = List<CardioSession>.of(sessions)
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    final kept = sorted.length > Retention.cardioSessions
        ? sorted.sublist(0, Retention.cardioSessions)
        : sorted;
    final safe = await _safeStore;
    final key = _storageKey;
    await safe.write(
      key,
      jsonEncode(kept.map((session) => session.toJson()).toList()),
      area: 'سجل الكارديو',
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
