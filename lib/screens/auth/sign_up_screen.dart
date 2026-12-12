import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_strings.dart';
import '../common/app_format.dart';
import '../../app/app_theme.dart';
import '../../services/auth/password_policy.dart';
import '../../services/auth_service.dart';
import '../../services/profile_data_store.dart';
import '../../services/profile_store.dart';
import '../../widgets/app_widgets.dart';
import '../profile/personal_information_screen.dart';
import 'login_screen.dart';
import 'registration_otp_screen.dart';
import '../../app/app_palette.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _dateController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _hidePassword = true;
  bool _hideConfirmPassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _dateController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? tr(context, 'required') : null;

  String? _validateEmail(String? value) {
    final email = (value ?? '').trim();
    if (email.isEmpty) return tr(context, 'required');
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      return tr(context, 'invalidEmail');
    }
    return null;
  }

  String? _validatePassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) return tr(context, 'required');
    if (!PasswordPolicy.isSatisfied(password)) {
      return tr(context, 'passwordWeak');
    }
    return null;
  }

  String? _validatePhone(String? value) {
    final phone = (value ?? '').trim();
    if (phone.isEmpty) return tr(context, 'enterPhone');
    final digits = appLatinDigits(phone).replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 7 || digits.length > 15) {
      return tr(context, 'enterPhone');
    }
    return null;
  }

  Future<void> _chooseDate() async {
    final now = DateTime.now();
    final latest = DateTime(now.year - 13, now.month, now.day);
    final initial = DateTime(now.year - 20, now.month, now.day);
    final selected = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(latest) ? latest : initial,
      firstDate: DateTime(1900),
      lastDate: latest,
      helpText: tr(context, 'chooseDate'),
    );
    if (selected != null) {
      _dateController.text = appFormatDateDmy(selected);
    }
  }

  Future<void> _createAccount() async {
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final firstName = _firstNameController.text.trim();
      final lastName = _lastNameController.text.trim();
      final email = _emailController.text.trim();

      final result = await AuthService.instance.signUp(
        firstName: firstName,
        lastName: lastName,
        email: email,
        phoneNumber: _phoneController.text.trim(),
        dateOfBirth: _dateController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) return;

      if (!result.ok) {
        // The account exists but cannot be used until the code the server
        // emailed is confirmed, so the sign-up carries on in the code screen
        // instead of ending with an error.
        if (result.error == AuthError.registrationPendingVerification) {
          await Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => RegistrationOtpScreen(
                email: email,
                onVerified: _finishSignUp,
              ),
            ),
          );
          return;
        }

        setState(() {
          _errorMessage =
              result.message ??
              (result.error == AuthError.emailExists
                  ? tr(context, 'emailExists')
                  : tr(context, 'signUpFailed'));
        });
        return;
      }

      await _finishSignUp();
    } catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = tr(context, 'signUpFailed'));
      if (kDebugMode) {
        debugPrint('Account creation failed: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// What a finished sign-up does, whether the server created the account in
  /// one step or after the emailed code: keep the details the user typed for
  /// the profile, and send a new account to the onboarding form.
  Future<void> _finishSignUp() async {
    await ProfileDataStore.save(
      ProfileData(
        fullName:
            '${_firstNameController.text.trim()} '
                    '${_lastNameController.text.trim()}'
                .trim(),
        phoneNumber: _phoneController.text.trim(),
        emailAddress: _emailController.text.trim(),
        dateOfBirth: _dateController.text.trim(),
      ),
    );

    // A new account must complete profile onboarding.
    await ProfileStore.setComplete(false);

    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const PersonalInformationScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    return AppPageLayout(
      showBrand: true,
      child: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tr(context, 'signUp'),
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(fontSize: 24),
              ),
              const SizedBox(height: 18),
              FormInput(
                label: tr(context, 'firstName'),
                hint: tr(context, 'firstNameHint'),
                controller: _firstNameController,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.givenName],
                textInputAction: TextInputAction.next,
                validator: (value) => (value ?? '').trim().isEmpty
                    ? tr(context, 'enterFirstName')
                    : null,
              ),
              const SizedBox(height: 15),
              FormInput(
                label: tr(context, 'lastName'),
                hint: tr(context, 'lastNameHint'),
                controller: _lastNameController,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.familyName],
                textInputAction: TextInputAction.next,
                validator: (value) => (value ?? '').trim().isEmpty
                    ? tr(context, 'enterLastName')
                    : null,
              ),
              const SizedBox(height: 15),
              FormInput(
                label: tr(context, 'dateOfBirth'),
                hint: tr(context, 'dateHint'),
                controller: _dateController,
                readOnly: true,
                onTap: _chooseDate,
                validator: _required,
              ),
              const SizedBox(height: 15),
              FormInput(
                label: tr(context, 'phone'),
                hint: tr(context, 'phoneHint'),
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                autofillHints: const [AutofillHints.telephoneNumber],
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                    RegExp(r'[0-9\u0660-\u0669+\s\-()]'),
                  ),
                ],
                validator: _validatePhone,
              ),
              const SizedBox(height: 15),
              FormInput(
                label: tr(context, 'email'),
                hint: tr(context, 'emailHint'),
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [
                  AutofillHints.newUsername,
                  AutofillHints.email,
                ],
                textInputAction: TextInputAction.next,
                validator: _validateEmail,
              ),
              const SizedBox(height: 15),
              FormInput(
                label: tr(context, 'password'),
                hint: tr(context, 'passwordHint'),
                controller: _passwordController,
                obscureText: _hidePassword,
                autofillHints: const [AutofillHints.newPassword],
                textInputAction: TextInputAction.next,
                onToggleVisibility: () =>
                    setState(() => _hidePassword = !_hidePassword),
                validator: _validatePassword,
              ),
              const SizedBox(height: 15),
              FormInput(
                label: tr(context, 'confirmPassword'),
                hint: tr(context, 'confirmPasswordHint'),
                controller: _confirmPasswordController,
                obscureText: _hideConfirmPassword,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _createAccount(),
                onToggleVisibility: () => setState(
                  () => _hideConfirmPassword = !_hideConfirmPassword,
                ),
                validator: (value) {
                  if ((value ?? '').isEmpty) return tr(context, 'required');
                  if (value != _passwordController.text) {
                    return tr(context, 'passwordMismatch');
                  }
                  return null;
                },
              ),
              const SizedBox(height: 13),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: appPalette.background,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(context, 'passwordRequirements'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 7),
                    _RequirementRow(text: tr(context, 'passwordMin')),
                    _RequirementRow(text: tr(context, 'passwordUpper')),
                    _RequirementRow(text: tr(context, 'passwordSpecial')),
                    _RequirementRow(text: tr(context, 'passwordNoSpace')),
                  ],
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(color: AppColors.error, fontSize: 13),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              PrimaryButton(
                label: tr(context, 'createAccount'),
                isLoading: _isLoading,
                onPressed: _createAccount,
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    tr(context, 'alreadyAccount'),
                    style: TextStyle(color: AppColors.mutedText, fontSize: 13),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    ),
                    child: Text(
                      tr(context, 'signIn'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RequirementRow extends StatelessWidget {
  const _RequirementRow({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '•  ',
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: AppColors.mutedText,
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
