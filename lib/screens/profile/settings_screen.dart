import 'notification_settings_screen.dart';

import 'package:flutter/material.dart';

import 'password_manager_screen.dart';
import '../../app/app_theme.dart';
import '../../services/auth_service.dart';
import '../auth/login_screen.dart';

/// Shared Settings screen used by the Settings row in My Profile and the
/// settings icon on Profile Details.
///
/// Notifications and Password & Security intentionally show a placeholder
/// message until their dedicated screens are implemented.
///
/// Account deletion currently removes profile data stored locally on this
/// device. Permanent server-side deletion must be connected to the backend.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  bool _isArabic(BuildContext context) =>
      Localizations.localeOf(context).languageCode == 'ar';

  String _text(BuildContext context, String en, String ar) =>
      _isArabic(context) ? ar : en;

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final isArabic = _isArabic(context);

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Directionality(
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            _text(context, 'Delete account?', 'حذف الحساب؟'),
            style: const TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            _text(
              context,
              'This will permanently delete this account and everything saved for it on this device: profile, workouts, water, sleep and nutrition. This action cannot be undone. Do you want to continue?',
              'سيؤدي ذلك إلى حذف هذا الحساب وكل ما هو محفوظ له على هذا الجهاز: الملف الشخصي والتمارين والمية والنوم والتغذية. لا يمكن التراجع عن هذا الإجراء. هل تريد المتابعة؟',
            ),
            style: const TextStyle(color: AppColors.mutedText, height: 1.45),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                _text(context, 'Cancel', 'إلغاء'),
                style: const TextStyle(color: AppColors.mutedText),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFD93636),
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
              ),
              child: Text(_text(context, 'Delete My Account', 'حذف حسابي')),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final deleted = await AuthService.instance.deleteCurrentAccount();
    if (!context.mounted) return;
    if (!deleted) {
      _showMessage(
        context,
        _text(
          context,
          'Could not delete the account. Please try again.',
          'تعذر حذف الحساب. حاول مرة أخرى.',
        ),
      );
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = _isArabic(context);

    final options = <_SettingsOption>[
      _SettingsOption(
        icon: Icons.notifications_none_rounded,
        title: _text(context, 'Notifications', 'الإشعارات'),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const NotificationSettingsScreen(),
            ),
          );
        },
      ),
      _SettingsOption(
        icon: Icons.lock_outline_rounded,
        title: _text(context, 'Password Manager', 'كلمة المرور'),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const PasswordManagerScreen(),
            ),
          );
        },
      ),
      _SettingsOption(
        icon: Icons.delete_outline_rounded,
        title: _text(context, 'Delete Account', 'حذف الحساب'),
        isDestructive: true,
        onTap: () => _confirmDeleteAccount(context),
      ),
    ];

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppColors.pageBackground,
        appBar: AppBar(
          backgroundColor: AppColors.pageBackground,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          title: Text(
            _text(context, 'Settings', 'الإعدادات'),
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
          leading: IconButton(
            tooltip: _text(context, 'Back', 'رجوع'),
            onPressed: () => Navigator.of(context).maybePop(),
            icon: Icon(
              isArabic
                  ? Icons.arrow_forward_ios_rounded
                  : Icons.arrow_back_ios_new_rounded,
              color: AppColors.primary,
            ),
          ),
        ),
        body: ListView.separated(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 20, 24),
          itemCount: options.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final option = options[index];
            final color = option.isDestructive
                ? const Color(0xFFD93636)
                : AppColors.primary;

            return Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                onTap: option.onTap,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 64),
                  padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 14, 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: option.isDestructive
                          ? const Color(0xFFF6DADA)
                          : const Color(0xFFE8EDF5),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(option.icon, color: color, size: 23),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          option.title,
                          style: TextStyle(
                            color: option.isDestructive
                                ? const Color(0xFFD93636)
                                : AppColors.text,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Icon(
                        isArabic
                            ? Icons.chevron_left_rounded
                            : Icons.chevron_right_rounded,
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
    this.isDestructive = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool isDestructive;
}
