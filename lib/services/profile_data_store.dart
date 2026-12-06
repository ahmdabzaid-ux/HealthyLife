import 'package:shared_preferences/shared_preferences.dart';

import 'account_scope.dart';
import 'api/api_routes.dart';

/// Local profile storage used while the backend integration is not available.
///
/// The backend contract (see [ApiRoutes]): `GET /profile`, `PUT /profile` with
/// the same fields, and `GET`/`POST /profile/weight` for the weight history.
/// Replace this implementation with the team's profile API when ready.
///
/// Height and weight are stored in metric units (centimetres, kilograms); the
/// unit switch only changes what the forms show.
class ProfileData {
  const ProfileData({
    required this.fullName,
    required this.phoneNumber,
    required this.emailAddress,
    required this.dateOfBirth,
    this.heightCm,
    this.currentWeightKg,
    this.targetWeightKg,
    this.gender,
    this.activityLevel,
    this.goal,
  });

  final String fullName;
  final String phoneNumber;
  final String emailAddress;
  final String dateOfBirth;

  /// Centimetres.
  final double? heightCm;

  /// Kilograms.
  final double? currentWeightKg;

  /// Kilograms.
  final double? targetWeightKg;

  /// `male` or `female`, as the onboarding form stores it.
  final String? gender;

  final String? activityLevel;
  final String? goal;

  bool get hasBodyMetrics =>
      heightCm != null ||
      currentWeightKg != null ||
      targetWeightKg != null ||
      gender != null;

  ProfileData copyWith({
    String? fullName,
    String? phoneNumber,
    String? emailAddress,
    String? dateOfBirth,
    double? heightCm,
    double? currentWeightKg,
    double? targetWeightKg,
    String? gender,
    String? activityLevel,
    String? goal,
  }) {
    return ProfileData(
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      emailAddress: emailAddress ?? this.emailAddress,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      heightCm: heightCm ?? this.heightCm,
      currentWeightKg: currentWeightKg ?? this.currentWeightKg,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
      gender: gender ?? this.gender,
      activityLevel: activityLevel ?? this.activityLevel,
      goal: goal ?? this.goal,
    );
  }
}

class ProfileDataStore {
  ProfileDataStore._();

  static String get _fullNameKey =>
      AccountScope.key('healthylife_profile_full_name');
  static String get _phoneKey =>
      AccountScope.key('healthylife_profile_phone_number');
  static String get _emailKey =>
      AccountScope.key('healthylife_profile_email_address');
  static String get _dobKey =>
      AccountScope.key('healthylife_profile_date_of_birth');
  static String get _heightKey =>
      AccountScope.key('healthylife_profile_height_cm');
  static String get _weightKey =>
      AccountScope.key('healthylife_profile_weight_kg');
  static String get _targetWeightKey =>
      AccountScope.key('healthylife_profile_target_weight_kg');
  static String get _genderKey => AccountScope.key('healthylife_profile_gender');
  static String get _activityKey =>
      AccountScope.key('healthylife_profile_activity_level');
  static String get _goalKey => AccountScope.key('healthylife_profile_goal');

  static const defaultProfile = ProfileData(
    fullName: '',
    phoneNumber: '',
    emailAddress: '',
    dateOfBirth: '',
  );

  static Future<ProfileData> load() async {
    final preferences = await SharedPreferences.getInstance();
    return ProfileData(
      fullName: preferences.getString(_fullNameKey) ?? defaultProfile.fullName,
      phoneNumber:
          preferences.getString(_phoneKey) ?? defaultProfile.phoneNumber,
      emailAddress:
          preferences.getString(_emailKey) ?? defaultProfile.emailAddress,
      dateOfBirth: preferences.getString(_dobKey) ?? defaultProfile.dateOfBirth,
      heightCm: preferences.getDouble(_heightKey),
      currentWeightKg: preferences.getDouble(_weightKey),
      targetWeightKg: preferences.getDouble(_targetWeightKey),
      gender: preferences.getString(_genderKey),
      activityLevel: preferences.getString(_activityKey),
      goal: preferences.getString(_goalKey),
    );
  }

  static Future<void> save(ProfileData profile) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_fullNameKey, profile.fullName.trim());
    await preferences.setString(_phoneKey, profile.phoneNumber.trim());
    await preferences.setString(_emailKey, profile.emailAddress.trim());
    await preferences.setString(_dobKey, profile.dateOfBirth.trim());
    await _writeOptionalString(
      preferences,
      _genderKey,
      profile.gender?.trim(),
    );
    await _writeOptionalString(
      preferences,
      _activityKey,
      profile.activityLevel?.trim(),
    );
    await _writeOptionalString(preferences, _goalKey, profile.goal?.trim());
    await _writeOptionalDouble(preferences, _heightKey, profile.heightCm);
    await _writeOptionalDouble(
      preferences,
      _weightKey,
      profile.currentWeightKg,
    );
    await _writeOptionalDouble(
      preferences,
      _targetWeightKey,
      profile.targetWeightKg,
    );
  }

  /// Writes only the body metrics, leaving the name, phone, email and date of
  /// birth untouched. Onboarding collects these before the profile form exists.
  static Future<ProfileData> saveBodyMetrics({
    required double heightCm,
    required double currentWeightKg,
    required double targetWeightKg,
    required String gender,
    String? activityLevel,
    String? goal,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setDouble(_heightKey, heightCm);
    await preferences.setDouble(_weightKey, currentWeightKg);
    await preferences.setDouble(_targetWeightKey, targetWeightKg);
    await preferences.setString(_genderKey, gender);
    await _writeOptionalString(preferences, _activityKey, activityLevel);
    await _writeOptionalString(preferences, _goalKey, goal);
    return load();
  }

  static Future<void> _writeOptionalString(
    SharedPreferences preferences,
    String key,
    String? value,
  ) async {
    if (value == null || value.isEmpty) {
      await preferences.remove(key);
      return;
    }
    await preferences.setString(key, value);
  }

  static Future<void> _writeOptionalDouble(
    SharedPreferences preferences,
    String key,
    double? value,
  ) async {
    if (value == null || !value.isFinite || value <= 0) {
      await preferences.remove(key);
      return;
    }
    await preferences.setDouble(key, value);
  }
}
