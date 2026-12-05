import 'package:shared_preferences/shared_preferences.dart';

import 'account_scope.dart';

/// Local profile storage used while the backend integration is not available.
/// Replace this implementation with the team's profile API when ready.
class ProfileData {
  const ProfileData({
    required this.fullName,
    required this.phoneNumber,
    required this.emailAddress,
    required this.dateOfBirth,
  });

  final String fullName;
  final String phoneNumber;
  final String emailAddress;
  final String dateOfBirth;

  ProfileData copyWith({
    String? fullName,
    String? phoneNumber,
    String? emailAddress,
    String? dateOfBirth,
  }) {
    return ProfileData(
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      emailAddress: emailAddress ?? this.emailAddress,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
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
    );
  }

  static Future<void> save(ProfileData profile) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_fullNameKey, profile.fullName.trim());
    await preferences.setString(_phoneKey, profile.phoneNumber.trim());
    await preferences.setString(_emailKey, profile.emailAddress.trim());
    await preferences.setString(_dobKey, profile.dateOfBirth.trim());
  }
}
