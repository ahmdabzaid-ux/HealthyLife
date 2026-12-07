import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/account_scope.dart';

/// Light, dark, or whatever the system is using.
///
/// Light is the default so an app that was never switched looks exactly as it
/// did before dark mode existed. The choice is stored per account, the same way
/// the language and the units are, and it comes back after a restart.
class AppThemeMode {
  AppThemeMode._();

  static const String _deviceKey = 'app_theme_mode';

  static final ValueNotifier<ThemeMode> current = ValueNotifier<ThemeMode>(
    ThemeMode.light,
  );

  static String get _activeKey => AccountScope.key(_deviceKey);

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    current.value = _parse(
      prefs.getString(_activeKey) ?? prefs.getString(_deviceKey),
    );
  }

  static Future<void> set(ThemeMode mode) async {
    current.value = mode;
    final prefs = await SharedPreferences.getInstance();
    if (AccountScope.isScoped) {
      await prefs.setString(_activeKey, _name(mode));
    } else {
      await prefs.setString(_deviceKey, _name(mode));
    }
  }

  /// "Light" / "Dark" / "System" in the app language.
  static String label(BuildContext context, ThemeMode mode) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    switch (mode) {
      case ThemeMode.light:
        return isArabic ? 'فاتح' : 'Light';
      case ThemeMode.dark:
        return isArabic ? 'غامق' : 'Dark';
      case ThemeMode.system:
        return isArabic ? 'حسب النظام' : 'System';
    }
  }

  static IconData icon(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return Icons.light_mode_rounded;
      case ThemeMode.dark:
        return Icons.dark_mode_rounded;
      case ThemeMode.system:
        return Icons.brightness_auto_rounded;
    }
  }

  static ThemeMode _parse(String? value) {
    switch (value) {
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      default:
        return ThemeMode.light;
    }
  }

  static String _name(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }
}
