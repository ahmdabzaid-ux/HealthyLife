import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../app_feedback.dart';

/// Which local row belongs to which server row, per module.
///
/// A pull and a write both use this: a row that came down from the server is
/// remembered by its server id, and a row the device created keeps the server
/// id it was given when it was sent. That is what stops the same drink, night,
/// weigh-in, meal or cardio session from appearing twice.
class SyncIdMap {
  SyncIdMap(this._values);

  static const String storageKey = 'healthylife.sync.ids.v1';

  final Map<String, Map<String, String>> _values;
  bool _dirty = false;

  static Future<SyncIdMap> load() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(storageKey);
      if (raw == null || raw.isEmpty) {
        return SyncIdMap(<String, Map<String, String>>{});
      }
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map) return SyncIdMap(<String, Map<String, String>>{});
      final Map<String, Map<String, String>> values =
          <String, Map<String, String>>{};
      for (final entry in decoded.entries) {
        final Object? value = entry.value;
        if (value is! Map) continue;
        values['${entry.key}'] = <String, String>{
          for (final field in value.entries) '${field.key}': '${field.value}',
        };
      }
      return SyncIdMap(values);
    } catch (error) {
      AppLog.warn('lib/services/api/sync_id_map.dart', error);
      return SyncIdMap(<String, Map<String, String>>{});
    }
  }

  String? localId(String module, String serverId) =>
      _values[module]?[serverId];

  /// The server id a local row was given, if it has one.
  String? serverId(String module, String localId) {
    final Map<String, String>? rows = _values[module];
    if (rows == null) return null;
    for (final entry in rows.entries) {
      if (entry.value == localId) return entry.key;
    }
    return null;
  }

  void link(String module, String serverId, String localId) {
    if (serverId.isEmpty || localId.isEmpty) return;
    (_values[module] ??= <String, String>{})[serverId] = localId;
    _dirty = true;
  }

  void unlink(String module, String localId) {
    final Map<String, String>? rows = _values[module];
    if (rows == null) return;
    final String? key = serverId(module, localId);
    if (key == null) return;
    rows.remove(key);
    _dirty = true;
  }

  Future<void> save() async {
    if (!_dirty) return;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(storageKey, jsonEncode(_values));
    } catch (error) {
      AppLog.warn('lib/services/api/sync_id_map.dart', error);
    }
  }
}
