/// Decoded local data, kept in memory between reads.
///
/// Every local repository stores its records as one JSON string inside
/// SharedPreferences, so a plain read parses the whole list. Screens read the
/// same data several times (the dashboard alone loads four summaries), and the
/// nutrition screen reads the food list once per logged entry. Parsing once and
/// reusing the result removes that cost.
///
/// The cache is keyed by the full preference key, which already carries the
/// account id, so two accounts can never see each other's data through it. It
/// is shared by every repository instance because the screens build their own.
class PrefsCache {
  PrefsCache._();

  static final Map<String, Object> _values = <String, Object>{};

  static T? get<T extends Object>(String key) {
    final value = _values[key];
    return value is T ? value : null;
  }

  static void put(String key, Object value) => _values[key] = value;

  static void invalidate(String key) => _values.remove(key);

  /// Drops every entry whose key starts with [prefix]. Used when a store is
  /// deleted wholesale.
  static void invalidatePrefix(String prefix) {
    for (final key in _values.keys.toList()) {
      if (key.startsWith(prefix)) _values.remove(key);
    }
  }

  /// Test helper: forget everything.
  static void clear() => _values.clear();
}
