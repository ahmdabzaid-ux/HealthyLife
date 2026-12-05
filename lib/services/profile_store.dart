import 'package:shared_preferences/shared_preferences.dart';

/// Prototype-only local flag. Replace with the backend profile response later.
/// Do not use this flag as the production source of truth for profile completion.
class ProfileStore {
  ProfileStore._();

  static const _profileCompleteKey = 'demo_profile_complete';

  static Future<bool> isComplete() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_profileCompleteKey) ?? false;
  }

  static Future<void> setComplete(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_profileCompleteKey, value);
  }
}
