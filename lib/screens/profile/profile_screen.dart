import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/profile_data_store.dart';
import '../../app/app_theme.dart';
import '../home/home_tabs.dart';
import '../nutrition/nutrition_support_screens.dart';
import '../../services/local_nutrition_repository.dart';
import 'help_screen.dart';
import 'legal_screen.dart';
import 'settings_screen.dart';
import '../../services/auth_service.dart';
import '../auth/login_screen.dart';
import 'profile_details_screen.dart';
import '../../services/account_scope.dart';
import '../../app/app_palette.dart';

/// HealthyLife profile hub.
///
/// Every menu entry opens a real screen: profile details, saved meals, the
/// privacy text, settings, help, and the home tabs. The avatar is changed from
/// Profile details > Edit.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  File? _profileImage;

  static String get _profileImagePathKey =>
      AccountScope.key('healthylife_profile_image_path');

  // Profile information
  String _profileFullName = ProfileDataStore.defaultProfile.fullName;

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';

  @override
  void initState() {
    super.initState();

    _loadSavedProfileImage();
    _loadProfileName();
  }

  Future<void> _loadProfileName() async {
    try {
      final profile = await ProfileDataStore.load();

      if (!mounted) return;

      setState(() {
        _profileFullName = profile.fullName.trim().isNotEmpty
            ? profile.fullName.trim()
            : ProfileDataStore.defaultProfile.fullName;
      });
    } catch (error) {
      debugPrint('Failed to load profile name: $error');
    }
  }

  Future<void> _loadSavedProfileImage() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final savedPath = preferences.getString(_profileImagePathKey);
      if (savedPath == null || !mounted) return;

      final savedFile = File(savedPath);
      if (await savedFile.exists() && mounted) {
        setState(() => _profileImage = savedFile);
      }
    } catch (_) {
      // If a saved image cannot be loaded, keep the default avatar.
    }
  }

  String _text(String en, String ar) => _isArabic ? ar : en;

  Future<void> _openDestination(_ProfileDestination destination) async {
    if (destination == _ProfileDestination.personalProfile) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(builder: (_) => const ProfileDetailsScreen()),
      );

      await _loadProfileName();
      await _loadSavedProfileImage();

      return;
    }

    // The Settings menu item and the gear button on Profile Details share
    // this exact screen.
    if (destination == _ProfileDestination.settings) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
      return;
    }

    // Saved meals are the closest thing the app has to favourites, and they
    // are real records, so the entry opens them instead of a placeholder.
    if (destination == _ProfileDestination.favorites) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => NutritionSavedMealsScreen(
            repository: LocalNutritionRepository(),
            date: DateTime.now(),
          ),
        ),
      );
      return;
    }

    if (destination == _ProfileDestination.help) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(builder: (_) => const HelpScreen()),
      );
      return;
    }

    if (destination == _ProfileDestination.privacyPolicy) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(builder: (_) => const LegalScreen()),
      );
      return;
    }

    // Nutrition, Workouts, Sleep and Progress are tabs of the home shell.
    final tab = destination.homeTab;
    if (tab != null) {
      HomeTabController.request(tab);
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }

  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: appPalette.surface,
        title: Text(
          _text('Log out?', 'تسجيل الخروج؟'),
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          _text(
            'You can sign in again with your email and password.',
            'يمكنك تسجيل الدخول مرة أخرى بالبريد الإلكتروني وكلمة المرور.',
          ),
          style: TextStyle(color: AppColors.mutedText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(_text('Cancel', 'إلغاء')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: appPalette.onPrimary,
            ),
            child: Text(_text('Continue', 'متابعة')),
          ),
        ],
      ),
    );

    if (!mounted || shouldLogout != true) return;
    await AuthService.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    final textDirection = _isArabic ? TextDirection.rtl : TextDirection.ltr;

    return Directionality(
      textDirection: textDirection,
      child: Scaffold(
        backgroundColor: AppColors.pageBackground,
        appBar: AppBar(
          backgroundColor: AppColors.pageBackground,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          leading: IconButton(
            tooltip: _text('Back', 'رجوع'),
            onPressed: () => Navigator.of(context).maybePop(),
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: AppColors.primary,
              size: 21,
            ),
          ),
          title: Text(
            _text('My Profile', 'ملفي الشخصي'),
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w800,
              fontSize: 20,
            ),
          ),
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 24),
            children: [
              _buildProfileIdentity(),
              const SizedBox(height: 24),
              _buildMenuTile(
                icon: Icons.person_outline_rounded,
                title: _text('Profile', 'الملف الشخصي'),
                destination: _ProfileDestination.personalProfile,
              ),
              _buildMenuTile(
                icon: Icons.favorite_border_rounded,
                title: _text('Saved meals', 'الوجبات المحفوظة'),
                destination: _ProfileDestination.favorites,
              ),
              _buildMenuTile(
                icon: Icons.lock_outline_rounded,
                title: _text('Privacy Policy', 'سياسة الخصوصية'),
                destination: _ProfileDestination.privacyPolicy,
              ),
              _buildMenuTile(
                icon: Icons.settings_outlined,
                title: _text('Settings', 'الإعدادات'),
                destination: _ProfileDestination.settings,
              ),
              _buildMenuTile(
                icon: Icons.help_outline_rounded,
                title: _text('Help', 'المساعدة'),
                destination: _ProfileDestination.help,
              ),
              _buildMenuTile(
                icon: Icons.logout_rounded,
                title: _text('Logout', 'تسجيل الخروج'),
                isDestructive: true,
                onTap: _confirmLogout,
              ),
            ],
          ),
        ),
        bottomNavigationBar: _buildBottomNavigation(),
      ),
    );
  }

  Widget _buildProfileIdentity() {
    return Column(
      children: [
        Semantics(
          image: true,
          label: _text('Profile photo', 'صورة الملف الشخصي'),
          child: SizedBox(
            width: 104,
            height: 104,
            child: CircleAvatar(
              radius: 52,
              backgroundColor: appPalette.tintBlue,
              backgroundImage: _profileImage == null
                  ? null
                  : FileImage(_profileImage!),
              child: _profileImage == null
                  ? Icon(
                      Icons.person_rounded,
                      color: AppColors.primary,
                      size: 62,
                    )
                  : null,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          _profileFullName,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.text,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _text('HealthyLife member', 'عضو في HealthyLife'),
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.mutedText, fontSize: 13),
        ),
      ],
    );
  }

  Widget _buildMenuTile({
    required IconData icon,
    required String title,
    _ProfileDestination? destination,
    VoidCallback? onTap,
    bool isDestructive = false,
  }) {
    final color = isDestructive ? appPalette.red : AppColors.primary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: appPalette.surface,
        borderRadius: BorderRadius.circular(17),
        child: InkWell(
          borderRadius: BorderRadius.circular(17),
          onTap:
              onTap ??
              () {
                if (destination != null) _openDestination(destination);
              },
          child: Container(
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 14, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: appPalette.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: appPalette.tintBlue,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 23),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: isDestructive ? color : AppColors.text,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: appPalette.tintBlue,
                  size: 25,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavigation() {
    final items = <_BottomNavItem>[
      _BottomNavItem(Icons.home_rounded, _text('Home', 'الرئيسية')),
      _BottomNavItem(Icons.restaurant_rounded, _text('Nutrition', 'التغذية')),
      _BottomNavItem(
        Icons.fitness_center_rounded,
        _text('Workouts', 'التمارين'),
      ),
      _BottomNavItem(Icons.bedtime_rounded, _text('Sleep', 'النوم')),
      _BottomNavItem(Icons.insights_rounded, _text('Progress', 'التقدم')),
    ];

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsetsDirectional.fromSTEB(12, 4, 12, 8),
        padding: const EdgeInsetsDirectional.fromSTEB(4, 8, 4, 8),
        decoration: BoxDecoration(
          color: appPalette.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: appPalette.border),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A1A3D78),
              blurRadius: 14,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: List.generate(items.length, (index) {
            final item = items[index];
            final selected = index == 0; // Profile is opened from Home.
            return Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  if (index == 0) {
                    Navigator.of(context).maybePop();
                  } else {
                    _openDestination(_bottomDestination(index));
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 4,
                    horizontal: 1,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        item.icon,
                        size: 22,
                        color: selected
                            ? AppColors.primary
                            : AppColors.mutedText,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: selected
                              ? AppColors.primary
                              : AppColors.mutedText,
                          fontSize: 13,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  _ProfileDestination _bottomDestination(int index) {
    switch (index) {
      case 1:
        return _ProfileDestination.nutrition;
      case 2:
        return _ProfileDestination.workouts;
      case 3:
        return _ProfileDestination.sleep;
      default:
        return _ProfileDestination.progress;
    }
  }
}

enum _ProfileDestination {
  personalProfile,
  favorites,
  privacyPolicy,
  settings,
  help,
  nutrition,
  workouts,
  sleep,
  progress;

  /// The home shell tab this destination shows, when it is a tab.
  int? get homeTab => switch (this) {
    _ProfileDestination.nutrition => HomeTabController.nutrition,
    _ProfileDestination.workouts => HomeTabController.workouts,
    _ProfileDestination.sleep => HomeTabController.sleep,
    _ProfileDestination.progress => HomeTabController.progress,
    _ => null,
  };
}

class _BottomNavItem {
  const _BottomNavItem(this.icon, this.label);

  final IconData icon;
  final String label;
}
