import 'package:shared_preferences/shared_preferences.dart';

import 'profile_photo_store.dart';

/// Keeps every locally stored value tied to one account.
///
/// Storage keys are namespaced with `@<accountId>` while someone is signed in.
/// Before the first sign-in (and in widget tests) keys keep their old,
/// unscoped form so existing prototype data can be claimed by the first
/// account created on the device.
///
/// Nothing may write while no account is set: those writes land in the shared
/// unscoped namespace, which no account owns and no deletion reaches.
class AccountScope {
  AccountScope._();

  static String? _accountId;

  static String? get accountId => _accountId;
  static bool get isScoped => _accountId != null;
  static String get id => _accountId ?? 'guest';

  static void set(String? accountId) => _accountId = accountId;

  static String key(String base) =>
      _accountId == null ? base : '$base@$_accountId';

  static String nutritionPrefix(String accountId) {
    final safe = accountId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    return 'healthylife_nutrition_${safe}_';
  }

  /// Data written before accounts existed has no owner. The first account
  /// created or signed in on this device claims it once, so nothing is lost.
  static const String _legacyClaimedKey = 'healthylife.legacy_data_claimed.v1';

  static const List<String> _legacyPrefixes = <String>[
    'healthylife.water.',
    'healthylife.sleep.',
    'healthylife.workouts.',
    'healthylife_profile_',
    'healthylife_notification_',
    'healthylife_settings_',
    'demo_profile_complete',
  ];

  static const String _legacyNutritionPrefix =
      'healthylife_nutrition_local_demo_user_';

  /// The namespace used when no account is set. Nothing should write there, and
  /// deleting an account clears it so it can never leak into the next one.
  static const String guestNutritionPrefix = 'healthylife_nutrition_guest_';

  static Future<void> claimLegacyData(String accountId) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_legacyClaimedKey) ?? false) return;

    final keys = prefs.getKeys().toList();
    for (final key in keys) {
      final matchesLegacy = _legacyPrefixes.any(
        (prefix) =>
            key == prefix || (key.startsWith(prefix) && !key.contains('@')),
      );
      if (matchesLegacy) {
        await _copyKey(prefs, key, '$key@$accountId');
      }
      if (key.startsWith(_legacyNutritionPrefix)) {
        final target = key.replaceFirst(
          _legacyNutritionPrefix,
          nutritionPrefix(accountId),
        );
        await _copyKey(prefs, key, target);
      }
    }
    await prefs.setBool(_legacyClaimedKey, true);
  }

  static Future<void> _copyKey(
    SharedPreferences prefs,
    String from,
    String to,
  ) async {
    if (from == to || prefs.containsKey(to)) return;
    final value = prefs.get(from);
    if (value == null) return;
    if (value is String) {
      await prefs.setString(to, value);
    } else if (value is bool) {
      await prefs.setBool(to, value);
    } else if (value is int) {
      await prefs.setInt(to, value);
    } else if (value is double) {
      await prefs.setDouble(to, value);
    } else if (value is List<String>) {
      await prefs.setStringList(to, value);
    } else {
      return;
    }
    await prefs.remove(from);
  }

  /// Removes every value this account owns, and nothing else.
  ///
  /// That includes the profile photo file: the path lives in the account's own
  /// preferences, and the picture must not outlive the account.
  static Future<void> deleteAccountData(String accountId) async {
    await ProfilePhotoStore.deleteForAccount(accountId);

    final prefs = await SharedPreferences.getInstance();
    final suffix = '@$accountId';
    final nutrition = nutritionPrefix(accountId);
    for (final key in prefs.getKeys().toList()) {
      if (key.endsWith(suffix) ||
          key.startsWith(nutrition) ||
          key.startsWith(guestNutritionPrefix)) {
        await prefs.remove(key);
      }
    }
  }
}
