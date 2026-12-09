import 'package:flutter/material.dart';

import '../../app/app_info.dart';
import '../../app/app_locale.dart';
import '../../app/app_theme_mode.dart';
import '../../services/auth_service.dart';
import '../../services/reminders/notification_preferences.dart';
import '../../services/reminders/reminder_coordinator.dart';
import '../../services/settings/unit_preferences.dart';
import '../auth/login_screen.dart';
import 'about_screen.dart';
import 'legal_screen.dart';
import '../../widgets/theme_mode_picker.dart';
import 'notification_settings_screen.dart';
import 'password_manager_screen.dart';
import '../../app/app_palette.dart';
import '../../app/app_strings.dart';
import '../../widgets/app_page_header.dart';

/// Shared Settings screen used by the Settings row in My Profile and the
/// settings icon on Profile Details.
///
/// Everything here is real: the language and units are stored per account, the
/// notification switches are the ones the reminder scheduler reads, sign out
/// ends the session, and deleting the account removes everything it owns on
/// this device. Server-only actions (email reset, Google sign-in, the reminder
/// types that need server content) are labelled as unavailable instead of
/// pretending to work.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  NotificationPreferences _notifications = NotificationPreferences.defaults;
  UnitPreferences _units = UnitPreferences.defaults;
  bool _isLoading = true;

  bool _isArabic(BuildContext context) =>
      Localizations.localeOf(context).languageCode == 'ar';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final notifications = await NotificationPreferences.load();
    final units = await UnitPreferences.load();
    if (!mounted) return;
    setState(() {
      _notifications = notifications;
      _units = units;
      _isLoading = false;
    });
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Future<void> _chooseLanguage(BuildContext context) async {
    final isArabic = AppLocale.current.value.languageCode == 'ar';
    final choice = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: appPalette.surface,
        title: Text(
          tr(context, 'language2'),
          style: TextStyle(color: appPalette.text, fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _choiceTile(
              dialogContext,
              label: 'العربية',
              selected: isArabic,
              onTap: () => Navigator.of(dialogContext).pop('ar'),
            ),
            _choiceTile(
              dialogContext,
              label: 'English',
              selected: !isArabic,
              onTap: () => Navigator.of(dialogContext).pop('en'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(tr(context, 'cancel')),
          ),
        ],
      ),
    );
    if (choice == null) return;
    await AppLocale.set(Locale(choice));
    await _load();
  }

  /// Light / dark / system. The row's subtitle reads the saved choice, so it
  /// is refreshed once the picker closes.
  Future<void> _chooseTheme(BuildContext context) async {
    await showThemeModePicker(context);
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _chooseUnits(BuildContext context) async {
    final metric = _units.metric;
    final choice = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: appPalette.surface,
        title: Text(
          tr(context, 'units'),
          style: TextStyle(color: appPalette.text, fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _choiceTile(
              dialogContext,
              label: tr(context, 'kgAndCm'),
              selected: metric,
              onTap: () => Navigator.of(dialogContext).pop(true),
            ),
            _choiceTile(
              dialogContext,
              label: tr(context, 'lbAndIn'),
              selected: !metric,
              onTap: () => Navigator.of(dialogContext).pop(false),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(tr(context, 'cancel')),
          ),
        ],
      ),
    );
    if (choice == null) return;
    await UnitPreferences.setMetric(choice);
    await _load();
  }

  Widget _choiceTile(
    BuildContext dialogContext, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: selected ? appPalette.accent : appPalette.text,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ),
            if (selected) Icon(Icons.check, color: appPalette.accent, size: 18),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: appPalette.surface,
        title: Text(
          tr(context, 'logOut'),
          style: TextStyle(color: appPalette.text, fontWeight: FontWeight.w800),
        ),
        content: Text(
          tr(context, 'youCanSignInAgainWithYourEmailAndPassword'),
          style: TextStyle(color: appPalette.muted, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              tr(context, 'cancel'),
              style: TextStyle(color: appPalette.muted),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: appPalette.primary,
              foregroundColor: appPalette.onPrimary,
              shape: const StadiumBorder(),
            ),
            child: Text(tr(context, 'logOut2')),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await AuthService.instance.signOut();
    await ReminderCoordinator.sync();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final isArabic = _isArabic(context);
    final passwordController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Directionality(
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: appPalette.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            tr(context, 'deleteAccount'),
            style: TextStyle(
              color: appPalette.text,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(
                  context,
                  'thisWillPermanentlyDeleteThisAccountAndEverythingSavedForItOnThisDeviceProfileWorkoutsWaterSleepNutritionAndSettingsThisActionCannotBeUndoneDoYouWantToContinue',
                ),
                style: TextStyle(color: appPalette.muted, height: 1.45),
              ),
              const SizedBox(height: 14),
              // The password is asked for here so that an unlocked device is
              // not enough to wipe the account.
              TextField(
                controller: passwordController,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                style: TextStyle(color: appPalette.text),
                decoration: InputDecoration(labelText: tr(context, 'password')),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                tr(context, 'cancel'),
                style: TextStyle(color: appPalette.muted),
              ),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: passwordController,
              builder: (context, value, _) => FilledButton(
                onPressed: value.text.isEmpty
                    ? null
                    : () => Navigator.of(dialogContext).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: appPalette.red,
                  foregroundColor: appPalette.onPrimary,
                  shape: const StadiumBorder(),
                ),
                child: Text(tr(context, 'deleteMyAccount')),
              ),
            ),
          ],
        ),
      ),
    );

    final password = passwordController.text;
    passwordController.dispose();
    if (confirmed != true || !context.mounted) return;

    final deleted = await AuthService.instance.deleteCurrentAccount(
      password: password,
    );
    await ReminderCoordinator.sync();
    if (!context.mounted) return;
    if (!deleted) {
      _showMessage(context, tr(context, 'theCurrentPasswordIsIncorrect'));
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    final isArabic = _isArabic(context);
    final languageName = AppLocale.current.value.languageCode == 'ar'
        ? 'العربية'
        : 'English';
    final notificationsOn = _notifications.generalEnabled;

    final options = <_SettingsOption>[
      _SettingsOption(
        icon: Icons.language_rounded,
        title: tr(context, 'language2'),
        subtitle: languageName,
        onTap: () => _chooseLanguage(context),
      ),
      _SettingsOption(
        icon: Icons.contrast_rounded,
        title: tr(context, 'appearance'),
        subtitle: AppThemeMode.label(context, AppThemeMode.current.value),
        onTap: () => _chooseTheme(context),
      ),
      _SettingsOption(
        icon: Icons.notifications_none_rounded,
        title: tr(context, 'notifications'),
        subtitle: notificationsOn ? tr(context, 'on') : tr(context, 'off'),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const NotificationSettingsScreen(),
            ),
          );
        },
      ),
      _SettingsOption(
        icon: Icons.straighten_rounded,
        title: tr(context, 'units'),
        subtitle: _units.metric
            ? tr(context, 'kgAndCm')
            : tr(context, 'lbAndIn'),
        onTap: () => _chooseUnits(context),
      ),
      _SettingsOption(
        icon: Icons.lock_outline_rounded,
        title: tr(context, 'passwordManager'),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const PasswordManagerScreen(),
            ),
          );
        },
      ),
      _SettingsOption(
        icon: Icons.info_outline_rounded,
        title: tr(context, 'about'),
        subtitle: '${AppInfo.name} ${AppInfo.version}',
        onTap: () {
          Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const AboutScreen()));
        },
      ),
      _SettingsOption(
        icon: Icons.privacy_tip_outlined,
        title: tr(context, 'privacyTerms'),
        onTap: () {
          Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const LegalScreen()));
        },
      ),
      _SettingsOption(
        icon: Icons.logout_rounded,
        title: tr(context, 'logOut2'),
        onTap: () => _confirmSignOut(context),
      ),
      _SettingsOption(
        icon: Icons.delete_outline_rounded,
        title: tr(context, 'deleteAccount2'),
        isDestructive: true,
        onTap: () => _confirmDeleteAccount(context),
      ),
    ];

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: appPalette.background,
        appBar: AppPageHeader(title: tr(context, 'settings')),
        body: _isLoading
            ? Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: appPalette.accent,
                  ),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 20, 24),
                itemCount: options.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final option = options[index];
                  final color = option.isDestructive
                      ? appPalette.red
                      : appPalette.accent;

                  return Material(
                    color: appPalette.surface,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      onTap: option.onTap,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 64),
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          14,
                          10,
                          14,
                          10,
                        ),
                        decoration: BoxDecoration(
                          color: appPalette.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: option.isDestructive
                                ? appPalette.tint(appPalette.red)
                                : appPalette.border,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(option.icon, color: color, size: 23),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    option.title,
                                    style: TextStyle(
                                      color: option.isDestructive
                                          ? appPalette.red
                                          : appPalette.text,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (option.subtitle != null) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      option.subtitle!,
                                      style: TextStyle(
                                        color: appPalette.muted,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            // chevron_right is mirrored by Flutter in RTL, so
                            // it already points the right way in Arabic.
                            Icon(
                              Icons.chevron_right_rounded,
                              color: color,
                              size: 23,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _SettingsOption {
  const _SettingsOption({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.isDestructive = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool isDestructive;
}
