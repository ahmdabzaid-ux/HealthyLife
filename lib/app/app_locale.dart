import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/account_scope.dart';

class AppLocale {
  AppLocale._();

  static const String _deviceKey = 'app_language';

  static final ValueNotifier<Locale> current = ValueNotifier<Locale>(
    const Locale('en'),
  );

  /// The signed-in account's language when there is one, otherwise the
  /// language this device was last set to.
  static String get _activeKey => AccountScope.key(_deviceKey);

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final languageCode =
        prefs.getString(_activeKey) ?? prefs.getString(_deviceKey) ?? 'en';
    current.value = Locale(languageCode == 'ar' ? 'ar' : 'en');
  }

  static Future<void> set(Locale locale) async {
    final safeLocale = Locale(locale.languageCode == 'ar' ? 'ar' : 'en');
    current.value = safeLocale;
    final prefs = await SharedPreferences.getInstance();
    if (AccountScope.isScoped) {
      await prefs.setString(_activeKey, safeLocale.languageCode);
    } else {
      await prefs.setString(_deviceKey, safeLocale.languageCode);
    }
  }

  static Future<void> toggle() async {
    await set(Locale(current.value.languageCode == 'ar' ? 'en' : 'ar'));
  }
}
