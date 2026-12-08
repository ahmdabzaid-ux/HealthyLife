import 'package:flutter/material.dart';

import '../../app/app_strings.dart';
import '../../app/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../../app/app_palette.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final email = (value ?? '').trim();
    if (email.isEmpty) return tr(context, 'required');
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      return tr(context, 'invalidEmail');
    }
    return null;
  }

  void _requestReset() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    // No email is sent yet: connect this button to the agreed backend endpoint.
    showAppMessage(context, tr(context, 'resetNotConnected'));
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    return AppPageLayout(
      showBrand: true,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr(context, 'forgotPassword'),
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontSize: 24),
            ),
            const SizedBox(height: 9),
            Text(
              tr(context, 'resetDescription'),
              style: TextStyle(color: AppColors.mutedText, height: 1.45),
            ),
            const SizedBox(height: 27),
            FormInput(
              label: tr(context, 'email'),
              hint: tr(context, 'emailHint'),
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              validator: _validateEmail,
            ),
            const SizedBox(height: 22),
            PrimaryButton(
              label: tr(context, 'resetPassword'),
              onPressed: _requestReset,
            ),
            const SizedBox(height: 14),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                tr(context, 'backToLogin'),
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
