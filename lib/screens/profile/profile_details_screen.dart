import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/app_theme.dart';
import '../common/app_format.dart';
import '../../services/account_scope.dart';
import '../../services/auth_service.dart';
import '../../services/profile_data_store.dart';
import 'settings_screen.dart';
import 'edit_profile_screen.dart';
import '../../app/app_palette.dart';
import '../../app/app_strings.dart';
import '../../widgets/app_page_header.dart';
import '../../services/app_feedback.dart';

/// Read-only profile details. The user edits these fields on EditProfileScreen.
class ProfileDetailsScreen extends StatefulWidget {
  const ProfileDetailsScreen({super.key});

  @override
  State<ProfileDetailsScreen> createState() => _ProfileDetailsScreenState();
}

class _ProfileDetailsScreenState extends State<ProfileDetailsScreen> {
  // Same account-scoped key Edit Profile writes, so the photo picked there
  // shows up here.
  static String get _profileImagePathKey =>
      AccountScope.key('healthylife_profile_image_path');

  ProfileData _profile = ProfileDataStore.defaultProfile;
  File? _profileImage;
  bool _isLoading = true;

  /// The email the account signs in with. It is shown apart from the contact
  /// email so the two can never be confused.
  String _accountEmail = '';

  String get _contactEmail => _profile.emailAddress.trim();

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await ProfileDataStore.load();
      final accountEmail = AuthService.instance.currentAccount?.email ?? '';
      final preferences = await SharedPreferences.getInstance();
      final savedPath = preferences.getString(_profileImagePathKey);
      File? image;
      if (savedPath != null) {
        final candidate = File(savedPath);
        if (await candidate.exists()) image = candidate;
      }
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _profileImage = image;
        _accountEmail = accountEmail;
        _isLoading = false;
      });
    } catch (error) {
      AppLog.warn('lib/screens/profile/profile_details_screen.dart', error);
      if (!mounted) return;
      setState(() => _isLoading = false);
      // The screen falls back to empty fields; say so instead of showing a
      // blank profile as if it were the user's own.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        AppFeedback.failure(
          context,
          message: tr(context, 'couldNotLoadYourProfileGoBackAndTryAgain'),
        );
      });
    }
  }

  Future<void> _editProfile() async {
    final updated = await Navigator.of(context).push<ProfileData>(
      MaterialPageRoute<ProfileData>(
        builder: (_) => EditProfileScreen(initialProfile: _profile),
      ),
    );
    if (!mounted) return;
    if (updated != null) {
      setState(() => _profile = updated);
    }
    await _loadProfile();
  }

  void _openSettings() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
  }

  String _displayValue(String value) {
    if (value.trim().isNotEmpty) return value.trim();
    return tr(context, 'notAddedYet');
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    final direction = _isArabic ? TextDirection.rtl : TextDirection.ltr;

    return Directionality(
      textDirection: direction,
      child: Scaffold(
        backgroundColor: AppColors.pageBackground,
        appBar: AppPageHeader(
          title: tr(context, 'profile'),
          actions: [
            IconButton(
              tooltip: tr(context, 'settings'),
              onPressed: _openSettings,
              icon: Icon(Icons.settings_outlined, color: AppColors.primary),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 28),
                  children: [
                    const SizedBox(height: 8),
                    Center(
                      child: Container(
                        width: 104,
                        height: 104,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: appPalette.tintBlue,
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: _profileImage == null
                            ? Icon(
                                Icons.person_rounded,
                                size: 64,
                                color: AppColors.primary,
                              )
                            : Image.file(
                                _profileImage!,
                                fit: BoxFit.cover,
                                cacheWidth:
                                    (104 *
                                            MediaQuery.devicePixelRatioOf(
                                              context,
                                            ))
                                        .round(),
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _profile.fullName.isEmpty
                          ? tr(context, 'yourName')
                          : _profile.fullName,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 26),
                    _ReadOnlyProfileField(
                      label: tr(context, 'fullName'),
                      value: _displayValue(_profile.fullName),
                      icon: Icons.person_outline_rounded,
                    ),
                    _ReadOnlyProfileField(
                      label: tr(context, 'phoneNumber'),
                      // A phone number keeps its left-to-right order, so the
                      // plus stays in front of the digits in Arabic.
                      value: appLtr(_displayValue(_profile.phoneNumber)),
                      icon: Icons.phone_outlined,
                    ),
                    _ReadOnlyProfileField(
                      label: tr(context, 'signInEmail'),
                      value: _displayValue(_accountEmail),
                      icon: Icons.lock_outline_rounded,
                    ),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: 4,
                        end: 4,
                        bottom: 14,
                      ),
                      child: Text(
                        tr(
                          context,
                          'thisIsTheEmailYouSignInWithItCannotBeChangedFromHere',
                        ),
                        style: TextStyle(
                          color: AppColors.mutedText,
                          fontSize: 12.5,
                          height: 1.4,
                        ),
                      ),
                    ),
                    if (_contactEmail.isNotEmpty &&
                        _contactEmail != _accountEmail)
                      _ReadOnlyProfileField(
                        label: tr(context, 'contactEmail'),
                        value: _displayValue(_contactEmail),
                        icon: Icons.email_outlined,
                      ),
                    _ReadOnlyProfileField(
                      label: tr(context, 'dateOfBirth2'),
                      value: _displayValue(_profile.dateOfBirth),
                      icon: Icons.calendar_month_outlined,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _editProfile,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: appPalette.onPrimary,
                          shape: const StadiumBorder(),
                          elevation: 0,
                        ),
                        child: Text(
                          tr(context, 'updateProfile'),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _ReadOnlyProfileField extends StatelessWidget {
  const _ReadOnlyProfileField({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 7),
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: appPalette.tintBlue,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: AppColors.primary.withValues(alpha: 0.8),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    value,
                    style: TextStyle(color: AppColors.text, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
