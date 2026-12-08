import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../../services/auth_service.dart';
import '../auth/forgot_password_screen.dart';
import '../../app/app_palette.dart';

/// Password Manager screen UI.
///
/// Local form validation is implemented here. Verifying the current password
/// and changing the real account password must be connected to the backend /
/// authentication provider before this action can update an account.
class PasswordManagerScreen extends StatefulWidget {
  const PasswordManagerScreen({super.key});

  @override
  State<PasswordManagerScreen> createState() => _PasswordManagerScreenState();
}

class _PasswordManagerScreenState extends State<PasswordManagerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _hideCurrentPassword = true;
  bool _hideNewPassword = true;
  bool _hideConfirmPassword = true;
  bool _isSubmitting = false;

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';

  String _text(String en, String ar) => _isArabic ? ar : en;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _validateCurrentPassword(String? value) {
    if ((value ?? '').isEmpty) {
      return _text('Enter your current password.', 'أدخل كلمة المرور الحالية.');
    }
    return null;
  }

  String? _validateNewPassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) {
      return _text('Enter a new password.', 'أدخل كلمة مرور جديدة.');
    }
    if (password.length < 8) {
      return _text('Use at least 8 characters.', 'استخدم 8 أحرف على الأقل.');
    }
    if (!RegExp(r'[A-Z]').hasMatch(password)) {
      return _text(
        'Include at least one uppercase letter (A-Z).',
        'يجب أن تحتوي على حرف إنجليزي كبير واحد على الأقل (A-Z).',
      );
    }
    if (!RegExp(r'[!@#\$%^&*(),.?":{}|<>_\-+\[\]\\/;=~`]').hasMatch(password)) {
      return _text(
        'Include at least one special character.',
        'يجب أن تحتوي على رمز خاص واحد على الأقل.',
      );
    }
    if (RegExp(r'\s').hasMatch(password)) {
      return _text(
        'Your password cannot contain spaces.',
        'لا يمكن أن تحتوي كلمة المرور على مسافات.',
      );
    }
    if (password == _currentPasswordController.text) {
      return _text(
        'The new password must differ from the current password.',
        'يجب أن تختلف كلمة المرور الجديدة عن الحالية.',
      );
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if ((value ?? '').isEmpty) {
      return _text('Confirm your new password.', 'أكد كلمة المرور الجديدة.');
    }
    if (value != _newPasswordController.text) {
      return _text('Passwords do not match.', 'كلمتا المرور غير متطابقتين.');
    }
    return null;
  }

  Future<void> _openForgotPassword() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const ForgotPasswordScreen()),
    );
  }

  Future<void> _changePassword() async {
    FocusScope.of(context).unfocus();
    if (_isSubmitting || !(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSubmitting = true);
    try {
      final changed = await AuthService.instance.changePassword(
        currentPassword: _currentPasswordController.text,
        newPassword: _newPasswordController.text,
      );
      if (!mounted) return;
      if (!changed) {
        _showMessage(
          _text(
            'The current password is incorrect.',
            'كلمة المرور الحالية غير صحيحة.',
          ),
        );
        return;
      }
      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
      _showMessage(
        _text('Your password has been changed.', 'تم تغيير كلمة المرور.'),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  InputDecoration _passwordDecoration({
    required bool isHidden,
    required VoidCallback onToggle,
  }) {
    return InputDecoration(
      filled: true,
      fillColor: AppColors.fieldFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColors.primary, width: 1.3),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColors.error, width: 1.3),
      ),
      suffixIcon: IconButton(
        tooltip: isHidden
            ? _text('Show password', 'إظهار كلمة المرور')
            : _text('Hide password', 'إخفاء كلمة المرور'),
        onPressed: onToggle,
        icon: Icon(
          isHidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          size: 19,
          color: AppColors.mutedText,
        ),
      ),
    );
  }

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        label,
        style: TextStyle(
          color: AppColors.text,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    final isArabic = _isArabic;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: appPalette.surface,
        appBar: AppBar(
          backgroundColor: appPalette.surface,
          foregroundColor: AppColors.primary,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          title: Text(
            _text('Password Manager', 'إدارة كلمة المرور'),
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          leading: IconButton(
            tooltip: _text('Back', 'رجوع'),
            onPressed: () => Navigator.of(context).maybePop(),
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 20,
              color: AppColors.primary,
            ),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 20, 24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _fieldLabel(
                          _text('Current Password', 'كلمة المرور الحالية'),
                        ),
                        TextFormField(
                          controller: _currentPasswordController,
                          obscureText: _hideCurrentPassword,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.password],
                          validator: _validateCurrentPassword,
                          decoration: _passwordDecoration(
                            isHidden: _hideCurrentPassword,
                            onToggle: () => setState(
                              () =>
                                  _hideCurrentPassword = !_hideCurrentPassword,
                            ),
                          ),
                        ),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: TextButton(
                            onPressed: _openForgotPassword,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 2,
                                vertical: 6,
                              ),
                              minimumSize: const Size(0, 32),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              _text('Forgot Password?', 'نسيت كلمة المرور؟'),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        _fieldLabel(
                          _text('New Password', 'كلمة المرور الجديدة'),
                        ),
                        TextFormField(
                          controller: _newPasswordController,
                          obscureText: _hideNewPassword,
                          textInputAction: TextInputAction.next,
                          validator: _validateNewPassword,
                          decoration: _passwordDecoration(
                            isHidden: _hideNewPassword,
                            onToggle: () => setState(
                              () => _hideNewPassword = !_hideNewPassword,
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        _fieldLabel(
                          _text(
                            'Confirm New Password',
                            'تأكيد كلمة المرور الجديدة',
                          ),
                        ),
                        TextFormField(
                          controller: _confirmPasswordController,
                          obscureText: _hideConfirmPassword,
                          textInputAction: TextInputAction.done,
                          validator: _validateConfirmPassword,
                          onFieldSubmitted: (_) => _changePassword(),
                          decoration: _passwordDecoration(
                            isHidden: _hideConfirmPassword,
                            onToggle: () => setState(
                              () =>
                                  _hideConfirmPassword = !_hideConfirmPassword,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 20),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _changePassword,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: appPalette.onPrimary,
                      disabledBackgroundColor: AppColors.primary.withValues(
                        alpha: 0.6,
                      ),
                      elevation: 0,
                      shape: const StadiumBorder(),
                    ),
                    child: _isSubmitting
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                appPalette.surface,
                              ),
                            ),
                          )
                        : Text(
                            _text('Change Password', 'تغيير كلمة المرور'),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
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
