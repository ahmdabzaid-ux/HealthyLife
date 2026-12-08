import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'data_integrity.dart';
import '../app_feedback.dart';

/// The little bit of SharedPreferences the JSON stores need, so tests can
/// make a write fail on purpose.
abstract class PrefsBackend {
  String? getString(String key);
  Future<bool> setString(String key, String value);
  Future<bool> remove(String key);
}

class SharedPrefsBackend implements PrefsBackend {
  const SharedPrefsBackend(this._prefs);

  final SharedPreferences _prefs;

  @override
  String? getString(String key) => _prefs.getString(key);

  @override
  Future<bool> setString(String key, String value) =>
      _prefs.setString(key, value);

  @override
  Future<bool> remove(String key) => _prefs.remove(key);
}

/// Reads and writes the JSON text the local repositories keep, without ever
/// leaving a half-written value behind and without losing the last good copy.
///
/// A write goes to a staging key first and is read back, the value that was
/// live becomes the backup, and only then does the live key change. A write
/// that dies halfway leaves a staging key behind, never a broken live value;
/// the next read promotes the staged text when the live one is gone.
///
/// A read that cannot decode the live text falls back to the backup, puts it
/// back in place and carries on. When neither copy can be read, the loss is
/// reported through [DataIntegrity] so the user hears about it instead of the
/// data quietly disappearing.
class SafeJsonStore {
  SafeJsonStore({required PrefsBackend backend, DataIntegrity? integrity})
    // A named parameter cannot be private, so the field is assigned here.
    // ignore: prefer_initializing_formals
    : _backend = backend,
      _integrity = integrity ?? DataIntegrity.instance;

  final PrefsBackend _backend;
  final DataIntegrity _integrity;

  static String backupKey(String key) => '$key.bak';
  static String stagingKey(String key) => '$key.staging';

  /// Reads [key] and turns it into a value with [build], which throws when the
  /// text does not have the expected shape.
  ///
  /// Returns null when there is nothing usable. That covers no data at all,
  /// which is normal, and data that could not be recovered, which is reported
  /// to the user.
  Future<T?> read<T>(
    String key, {
    required String area,
    required T Function(Object? decoded) build,
  }) async {
    final String? live = _backend.getString(key);

    if (live == null || live.isEmpty) {
      // A write that stopped between staging and promoting leaves the newest
      // text in the staging key.
      final String? staged = _backend.getString(stagingKey(key));
      if (staged != null && staged.isNotEmpty) {
        final _Parsed<T>? promoted = _tryBuild(staged, build);
        if (promoted != null) {
          await _backend.setString(key, staged);
          await _backend.remove(stagingKey(key));
          _integrity.report(
            DataIssue(
              area: area,
              recovered: true,
              cause: 'interrupted write completed',
            ),
          );
          return promoted.value;
        }
      }
      return null;
    }

    final _Parsed<T>? parsed = _tryBuild(live, build);
    if (parsed != null) return parsed.value;

    final String? backup = _backend.getString(backupKey(key));
    if (backup != null && backup.isNotEmpty) {
      final _Parsed<T>? fromBackup = _tryBuild(backup, build);
      if (fromBackup != null) {
        await _backend.setString(key, backup);
        _integrity.report(
          DataIssue(
            area: area,
            recovered: true,
            cause: 'live text unreadable, backup restored',
          ),
        );
        return fromBackup.value;
      }
    }

    _integrity.report(
      DataIssue(
        area: area,
        recovered: false,
        cause: 'live text and backup both unreadable',
      ),
    );
    return null;
  }

  /// Reads a stored JSON list. Text that is not a list counts as corrupt, so
  /// a wrong shape falls back to the backup instead of emptying the screen.
  Future<List<Object?>?> readList(String key, {required String area}) =>
      read<List<Object?>?>(
        key,
        area: area,
        build: (Object? decoded) {
          if (decoded is! List) throw const FormatException('expected a list');
          return decoded;
        },
      );

  /// Reads a stored JSON object, with the same rules as [readList].
  Future<Map<String, Object?>?> readMap(String key, {required String area}) =>
      read<Map<String, Object?>?>(
        key,
        area: area,
        build: (Object? decoded) {
          if (decoded is! Map) {
            throw const FormatException('expected an object');
          }
          return decoded.map(
            (Object? key, Object? value) =>
                MapEntry<String, Object?>(key.toString(), value),
          );
        },
      );

  /// Writes [text] as the new live value and keeps the old one as the backup.
  Future<void> write(String key, String text, {required String area}) async {
    final String staging = stagingKey(key);
    final bool staged = await _backend.setString(staging, text);
    if (!staged || _backend.getString(staging) != text) {
      await _backend.remove(staging);
      _integrity.report(
        DataIssue(area: area, recovered: false, cause: 'staging write failed'),
      );
      throw StateError('Could not stage $key');
    }

    final String? previous = _backend.getString(key);
    if (previous != null && previous.isNotEmpty && previous != text) {
      await _backend.setString(backupKey(key), previous);
    }

    final bool written = await _backend.setString(key, text);
    if (!written) {
      _integrity.report(
        DataIssue(area: area, recovered: false, cause: 'live write failed'),
      );
      throw StateError('Could not write $key');
    }
    await _backend.remove(staging);
  }

  /// Drops the value, its backup and any staged text.
  Future<void> delete(String key) async {
    await _backend.remove(key);
    await _backend.remove(backupKey(key));
    await _backend.remove(stagingKey(key));
  }

  _Parsed<T>? _tryBuild<T>(String raw, T Function(Object? decoded) build) {
    try {
      return _Parsed<T>(build(jsonDecode(raw)));
    } catch (error) {
      AppLog.warn('lib/services/storage/safe_json_store.dart', error);
      return null;
    }
  }
}

class _Parsed<T> {
  const _Parsed(this.value);

  final T value;
}
