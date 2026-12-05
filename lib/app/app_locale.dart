import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppLocale {
  AppLocale._();

  static final ValueNotifier<Locale> current =
      ValueNotifier<Locale>(const Locale('en'));

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final languageCode = prefs.getString('app_language') ?? 'en';
    current.value = Locale(languageCode == 'ar' ? 'ar' : 'en');
  }

  static Future<void> set(Locale locale) async {
    final safeLocale = Locale(locale.languageCode == 'ar' ? 'ar' : 'en');
    current.value = safeLocale;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_language', safeLocale.languageCode);
  }

  static Future<void> toggle() async {
    await set(Locale(current.value.languageCode == 'ar' ? 'en' : 'ar'));
  }
}
