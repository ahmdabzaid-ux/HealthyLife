import 'package:shared_preferences/shared_preferences.dart';

import '../account_scope.dart';

/// Notification switches, stored per account.
///
/// Only the three switches that control real delivery live here. The reminder
/// types that need the server are not stored: they are shown as unavailable.
class NotificationPreferences {
  const NotificationPreferences({
    required this.generalEnabled,
    required this.soundEnabled,
    required this.vibrationEnabled,
  });

  final bool generalEnabled;
  final bool soundEnabled;
  final bool vibrationEnabled;

  static const NotificationPreferences defaults = NotificationPreferences(
    generalEnabled: true,
    soundEnabled: true,
    vibrationEnabled: false,
  );

  // Same key names as before accounts existed, so the first account on the
  // device claims the values the user already chose.
  static String get generalKey =>
      AccountScope.key('healthylife_notification_general_enabled');
  static String get soundKey =>
      AccountScope.key('healthylife_notification_sound_enabled');
  static String get vibrationKey =>
      AccountScope.key('healthylife_notification_vibration_enabled');

  static Future<NotificationPreferences> load() async {
    final prefs = await SharedPreferences.getInstance();
    return NotificationPreferences(
      generalEnabled: prefs.getBool(generalKey) ?? defaults.generalEnabled,
      soundEnabled: prefs.getBool(soundKey) ?? defaults.soundEnabled,
      vibrationEnabled:
          prefs.getBool(vibrationKey) ?? defaults.vibrationEnabled,
    );
  }

  static Future<void> setGeneral(bool value) => _write(generalKey, value);

  static Future<void> setSound(bool value) => _write(soundKey, value);

  static Future<void> setVibration(bool value) => _write(vibrationKey, value);

  static Future<void> _write(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }
}
