import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/profile_data_store.dart';
import '../../app/app_theme.dart';
import '../home/home_tabs.dart';
import '../nutrition/nutrition_support_screens.dart';
import '../../services/local_nutrition_repository.dart';
import 'legal_screen.dart';
import 'settings_screen.dart';
import '../../services/auth_service.dart';
import '../auth/login_screen.dart';
import 'profile_details_screen.dart';
import '../../services/account_scope.dart';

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

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _ProfileDestinationScreen(
          destination: destination,
          isArabic: _isArabic,
        ),
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text(
          _text('Log out?', 'تسجيل الخروج؟'),
          style: const TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          _text(
            'You can sign in again with your email and password.',
            'يمكنك تسجيل الدخول مرة أخرى بالبريد الإلكتروني وكلمة المرور.',
          ),
          style: const TextStyle(color: AppColors.mutedText),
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
              foregroundColor: Colors.white,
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
              _isArabic
                  ? Icons.arrow_forward_ios_rounded
                  : Icons.arrow_back_ios_new_rounded,
              color: AppColors.primary,
              size: 21,
            ),
          ),
          title: Text(
            _text('My Profile', 'ملفي الشخصي'),
            style: const TextStyle(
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
          button: false,
          child: GestureDetector(
            onTap: null,
            child: SizedBox(
              width: 104,
              height: 104,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  CircleAvatar(
                    radius: 52,
                    backgroundColor: const Color(0xFFDDEBFF),
                    backgroundImage: _profileImage == null
                        ? null
                        : FileImage(_profileImage!),
                    child: _profileImage == null
                        ? const Icon(
                            Icons.person_rounded,
                            color: AppColors.primary,
                            size: 62,
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          _profileFullName,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.text,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _text('HealthyLife member', 'عضو في HealthyLife'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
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
    final color = isDestructive ? const Color(0xFFD94A4A) : AppColors.primary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.white,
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
              border: Border.all(color: const Color(0xFFE8EDF5)),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: const BoxDecoration(
                    color: Color(0xFFEAF1FF),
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
                  _isArabic
                      ? Icons.chevron_left_rounded
                      : Icons.chevron_right_rounded,
                  color: const Color(0xFFB9CCFF),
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
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFE8EDF5)),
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
                          fontSize: 10,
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

class _ProfileDestinationScreen extends StatelessWidget {
  const _ProfileDestinationScreen({
    required this.destination,
    required this.isArabic,
  });

  final _ProfileDestination destination;
  final bool isArabic;

  String get _title {
    switch (destination) {
      case _ProfileDestination.personalProfile:
        return isArabic ? 'الملف الشخصي' : 'Profile';
      case _ProfileDestination.favorites:
        return isArabic ? 'المفضلة' : 'Favorite';
      case _ProfileDestination.privacyPolicy:
        return isArabic ? 'سياسة الخصوصية' : 'Privacy Policy';
      case _ProfileDestination.settings:
        return isArabic ? 'الإعدادات' : 'Settings';
      case _ProfileDestination.help:
        return isArabic ? 'المساعدة' : 'Help';
      case _ProfileDestination.nutrition:
        return isArabic ? 'التغذية' : 'Nutrition';
      case _ProfileDestination.workouts:
        return isArabic ? 'التمارين' : 'Workouts';
      case _ProfileDestination.sleep:
        return isArabic ? 'النوم' : 'Sleep';
      case _ProfileDestination.progress:
        return isArabic ? 'التقدم' : 'Progress';
    }
  }

  IconData get _icon {
    switch (destination) {
      case _ProfileDestination.personalProfile:
        return Icons.person_outline_rounded;
      case _ProfileDestination.favorites:
        return Icons.favorite_border_rounded;
      case _ProfileDestination.privacyPolicy:
        return Icons.lock_outline_rounded;
      case _ProfileDestination.settings:
        return Icons.settings_outlined;
      case _ProfileDestination.help:
        return Icons.help_outline_rounded;
      case _ProfileDestination.nutrition:
        return Icons.restaurant_rounded;
      case _ProfileDestination.workouts:
        return Icons.fitness_center_rounded;
      case _ProfileDestination.sleep:
        return Icons.bedtime_rounded;
      case _ProfileDestination.progress:
        return Icons.insights_rounded;
    }
  }

  String get _message {
    switch (destination) {
      case _ProfileDestination.personalProfile:
        return isArabic
            ? 'هنا هنضيف بيانات الحساب وإمكانية تعديل المعلومات الشخصية.'
            : 'Account details and personal information editing will be added here.';
      case _ProfileDestination.favorites:
        return isArabic
            ? 'العناصر المفضلة هتظهر هنا لما نضيف الميزة.'
            : 'Your saved favorites will appear here when this feature is implemented.';
      case _ProfileDestination.privacyPolicy:
        return isArabic
            ? 'سيتم إضافة سياسة الخصوصية المعتمدة هنا.'
            : 'The approved privacy policy will be added here.';
      case _ProfileDestination.settings:
        return isArabic
            ? 'إعدادات اللغة والحساب والتفضيلات هتكون هنا.'
            : 'Language, account, and app preferences will be available here.';
      case _ProfileDestination.help:
        return isArabic
            ? 'كل بياناتك (الملف الشخصي، المياه، التغذية، النوم، التمارين) محفوظة على '
                  'جهازك بس، ومفيش نسخة على أي سيرفر، فمفيش نسخ احتياطي تلقائي. '
                  'تقدر تحذف حسابك وكل بياناته من الإعدادات > الحساب. '
                  'التذكيرات بتتجدول على الجهاز، ولازم إذن الإشعارات من النظام عشان توصل. '
                  'الأكل والكارديو وتحليل التمارين هتشتغل لما السيرفر يتوصل.'
            : 'All your data (profile, water, nutrition, sleep, workouts) is stored '
                  'on this device only. There is no server copy, so there is no '
                  'automatic backup. You can delete your account and everything it '
                  'stored from Settings > Account. Reminders are scheduled on the '
                  'device and need the system notification permission to arrive. '
                  'Food search, cardio and the exercise assistant need the server.';
      case _ProfileDestination.nutrition:
        return isArabic
            ? 'شاشة التغذية سيتم تنفيذها لاحقًا.'
            : 'The Nutrition screen will be implemented later.';
      case _ProfileDestination.workouts:
        return isArabic
            ? 'شاشة التمارين سيتم تنفيذها لاحقًا.'
            : 'The Workouts screen will be implemented later.';
      case _ProfileDestination.sleep:
        return isArabic
            ? 'شاشة النوم سيتم تنفيذها لاحقًا.'
            : 'The Sleep screen will be implemented later.';
      case _ProfileDestination.progress:
        return isArabic
            ? 'شاشة التقدم الصحي سيتم تنفيذها لاحقًا.'
            : 'The Progress screen will be implemented later.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppColors.pageBackground,
        appBar: AppBar(
          backgroundColor: AppColors.pageBackground,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: Text(
            _title,
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
          centerTitle: true,
          leading: IconButton(
            tooltip: isArabic ? 'رجوع' : 'Back',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: Icon(
              isArabic
                  ? Icons.arrow_forward_ios_rounded
                  : Icons.arrow_back_ios_new_rounded,
              color: AppColors.primary,
            ),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 82,
                  height: 82,
                  decoration: const BoxDecoration(
                    color: Color(0xFFEAF1FF),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(_icon, size: 42, color: AppColors.primary),
                ),
                const SizedBox(height: 18),
                Text(
                  _title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
