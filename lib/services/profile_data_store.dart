import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'account_scope.dart';
import 'api/api_profile_sync.dart';
import 'storage/secure_store.dart';

/// Local profile storage used while the backend integration is not available.
///
/// The backend contract: `GET /profile`, `PUT /profile` with
/// the same fields, and `GET`/`POST /profile/weight` for the weight history.
/// Replace this implementation with the team's profile API when ready.
///
/// Height and weight are stored in metric units (centimetres, kilograms); the
/// unit switch only changes what the forms show.
///
/// The record carries a name, a phone number, an email and a date of birth, so
/// it lives in [SecureStore] rather than in SharedPreferences. Records written
/// by older builds are moved out of SharedPreferences the first time they are
/// read.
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

  Map<String, dynamic> toJson() => <String, dynamic>{
    'fullName': fullName,
    'phoneNumber': phoneNumber,
    'emailAddress': emailAddress,
    'dateOfBirth': dateOfBirth,
    if (heightCm != null) 'heightCm': heightCm,
    if (currentWeightKg != null) 'currentWeightKg': currentWeightKg,
    if (targetWeightKg != null) 'targetWeightKg': targetWeightKg,
    if (gender != null) 'gender': gender,
    if (activityLevel != null) 'activityLevel': activityLevel,
    if (goal != null) 'goal': goal,
  };

  factory ProfileData.fromJson(Map<String, dynamic> json) => ProfileData(
    fullName: json['fullName'] as String? ?? '',
    phoneNumber: json['phoneNumber'] as String? ?? '',
    emailAddress: json['emailAddress'] as String? ?? '',
    dateOfBirth: json['dateOfBirth'] as String? ?? '',
    heightCm: (json['heightCm'] as num?)?.toDouble(),
    currentWeightKg: (json['currentWeightKg'] as num?)?.toDouble(),
    targetWeightKg: (json['targetWeightKg'] as num?)?.toDouble(),
    gender: json['gender'] as String?,
    activityLevel: json['activityLevel'] as String?,
    goal: json['goal'] as String?,
  );
}

class ProfileDataStore {
  ProfileDataStore._();

  /// One encrypted record per account.
  static String get _recordKey =>
      AccountScope.key('healthylife_profile.record.v1');

  /// The separate SharedPreferences keys older builds wrote. They are read
  /// once, copied into [_recordKey] and removed.
  static const String _legacyFullName = 'healthylife_profile_full_name';
  static const String _legacyPhone = 'healthylife_profile_phone_number';
  static const String _legacyEmail = 'healthylife_profile_email_address';
  static const String _legacyDateOfBirth = 'healthylife_profile_date_of_birth';
  static const String _legacyHeight = 'healthylife_profile_height_cm';
  static const String _legacyWeight = 'healthylife_profile_weight_kg';
  static const String _legacyTargetWeight =
      'healthylife_profile_target_weight_kg';
  static const String _legacyGender = 'healthylife_profile_gender';
  static const String _legacyActivity = 'healthylife_profile_activity_level';
  static const String _legacyGoal = 'healthylife_profile_goal';

  static const List<String> _legacyKeys = <String>[
    _legacyFullName,
    _legacyPhone,
    _legacyEmail,
    _legacyDateOfBirth,
    _legacyHeight,
    _legacyWeight,
    _legacyTargetWeight,
    _legacyGender,
    _legacyActivity,
    _legacyGoal,
  ];

  static const defaultProfile = ProfileData(
    fullName: '',
    phoneNumber: '',
    emailAddress: '',
    dateOfBirth: '',
  );

  static Future<ProfileData> load() async {
    final record = await _readRecord();
    if (record != null) return record;
    final migrated = await _migrateLegacyProfile();
    return migrated ?? defaultProfile;
  }

  static Future<void> save(ProfileData profile) async {
    await _writeRecord(
      ProfileData(
        fullName: profile.fullName.trim(),
        phoneNumber: profile.phoneNumber.trim(),
        emailAddress: profile.emailAddress.trim(),
        dateOfBirth: profile.dateOfBirth.trim(),
        heightCm: _cleanMetric(profile.heightCm),
        currentWeightKg: _cleanMetric(profile.currentWeightKg),
        targetWeightKg: _cleanMetric(profile.targetWeightKg),
        gender: _cleanText(profile.gender),
        activityLevel: _cleanText(profile.activityLevel),
        goal: _cleanText(profile.goal),
      ),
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
    final current = await load();
    // Built field by field: an empty optional value has to clear the stored
    // one, which copyWith cannot do.
    final updated = ProfileData(
      fullName: current.fullName,
      phoneNumber: current.phoneNumber,
      emailAddress: current.emailAddress,
      dateOfBirth: current.dateOfBirth,
      heightCm: heightCm,
      currentWeightKg: currentWeightKg,
      targetWeightKg: targetWeightKg,
      gender: gender,
      activityLevel: _cleanText(activityLevel),
      goal: _cleanText(goal),
    );
    await _writeRecord(updated);
    return updated;
  }

  /// Removes this account's profile record, so nothing outlives the account.
  static Future<void> deleteForAccount(String accountId) async {
    await SecureStore.instance.delete(
      'healthylife_profile.record.v1@$accountId',
    );
  }

  static Future<ProfileData?> _readRecord() async {
    String? raw;
    try {
      raw = await SecureStore.instance.read(_recordKey);
    } catch (_) {
      // An unreadable keystore reads as an empty profile rather than a crash.
      return null;
    }
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return ProfileData.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return null;
    }
  }

  static Future<void> _writeRecord(ProfileData profile) async {
    await SecureStore.instance.write(_recordKey, jsonEncode(profile.toJson()));
    // The device record is what the app reads; the backend copy is best
    // effort and never blocks or fails the save.
    await ApiProfileSync.instance.push(profile);
  }

  /// Copies a record written by an older build into the encrypted store and
  /// removes the plain copy. Returns null when there is nothing to move.
  static Future<ProfileData?> _migrateLegacyProfile() async {
    final preferences = await SharedPreferences.getInstance();
    final hasLegacy = _legacyKeys.any(
      (key) => preferences.containsKey(AccountScope.key(key)),
    );
    if (!hasLegacy) return null;

    final migrated = ProfileData(
      fullName: preferences.getString(AccountScope.key(_legacyFullName)) ?? '',
      phoneNumber: preferences.getString(AccountScope.key(_legacyPhone)) ?? '',
      emailAddress: preferences.getString(AccountScope.key(_legacyEmail)) ?? '',
      dateOfBirth:
          preferences.getString(AccountScope.key(_legacyDateOfBirth)) ?? '',
      heightCm: preferences.getDouble(AccountScope.key(_legacyHeight)),
      currentWeightKg: preferences.getDouble(AccountScope.key(_legacyWeight)),
      targetWeightKg: preferences.getDouble(
        AccountScope.key(_legacyTargetWeight),
      ),
      gender: preferences.getString(AccountScope.key(_legacyGender)),
      activityLevel: preferences.getString(AccountScope.key(_legacyActivity)),
      goal: preferences.getString(AccountScope.key(_legacyGoal)),
    );
    await _writeRecord(migrated);
    for (final key in _legacyKeys) {
      await preferences.remove(AccountScope.key(key));
    }
    return migrated;
  }

  static String? _cleanText(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  static double? _cleanMetric(double? value) {
    if (value == null || !value.isFinite || value <= 0) return null;
    return value;
  }
}
