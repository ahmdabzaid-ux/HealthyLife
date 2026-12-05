import 'package:flutter/material.dart';

import '../../app/app_strings.dart';
import '../../app/app_theme.dart';
import '../../services/auth_service.dart';
import '../../services/profile_store.dart';
import '../../widgets/app_widgets.dart';
import '../profile/personal_information_screen.dart';
import 'login_screen.dart';
import '../../services/profile_data_store.dart';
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

  bool _passwordIsValid(String password) {
    return password.length >= 8 &&
        RegExp(r'[A-Z]').hasMatch(password) &&
        RegExp(r'[^A-Za-z0-9]').hasMatch(password);
  }

  String? _validatePassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) return tr(context, 'required');
    if (!_passwordIsValid(password)) return tr(context, 'passwordWeak');
    return null;
  }

  Future<void> _chooseDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 20, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: tr(context, 'chooseDate'),
    );
    if (selected != null) {
      final day = selected.day.toString().padLeft(2, '0');
      final month = selected.month.toString().padLeft(2, '0');
      _dateController.text = '$day/$month/${selected.year}';
    }
  }

  Future<void> _createAccount() async {
  FocusScope.of(context).unfocus();

  if (!_formKey.currentState!.validate()) return;

  if (_passwordController.text !=
      _confirmPasswordController.text) {
    showAppMessage(context, tr(context, 'passwordMismatch'));
    return;
  }

  setState(() => _isLoading = true);

  try {
    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final email = _emailController.text.trim();

    // Create the demo account.
    final success = await DemoAuthService.signUp(
      firstName: firstName,
      lastName: lastName,
      email: email,
      password: _passwordController.text,
    );

    if (!mounted) return;

    if (!success) {
      showAppMessage(context, tr(context, 'demoNotice'));
      return;
    }

    // Save the new account's profile data.
    // Clear personal data belonging to a previous local account.
    await ProfileDataStore.save(
      ProfileData(
        fullName: '$firstName $lastName'.trim(),
        phoneNumber: _phoneController.text.trim(),
        emailAddress: email,
        dateOfBirth: _dateController.text.trim(),
      ),
    );

    // A new account must complete profile onboarding.
    await ProfileStore.setComplete(false);

    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const PersonalInformationScreen(),
      ),
      (route) => false,
    );
  } catch (error) {
    if (!mounted) return;

    showAppMessage(
      context,
      'Could not create the account. Please try again.',
    );

    debugPrint('Account creation failed: $error');
  } finally {
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }
}

  @override
  Widget build(BuildContext context) {
    return AppPageLayout(
      title: tr(context, 'newAccount'),
      showBrand: true,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr(context, 'signUp'),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 24),
            ),
            const SizedBox(height: 18),
            FormInput(
              label: tr(context, 'firstName'),
              hint: tr(context, 'firstNameHint'),
              controller: _firstNameController,
              textCapitalization: TextCapitalization.words,
              validator: (value) => (value ?? '').trim().isEmpty ? tr(context, 'enterFirstName') : null,
            ),
            const SizedBox(height: 15),
            FormInput(
              label: tr(context, 'lastName'),
              hint: tr(context, 'lastNameHint'),
              controller: _lastNameController,
              textCapitalization: TextCapitalization.words,
              validator: (value) => (value ?? '').trim().isEmpty ? tr(context, 'enterLastName') : null,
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
              validator: (value) {
                final phone = (value ?? '').trim();
                if (phone.isEmpty) return tr(context, 'enterPhone');
                if (phone.replaceAll(RegExp(r'[^0-9]'), '').length < 7) return tr(context, 'enterPhone');
                return null;
              },
            ),
            const SizedBox(height: 15),
            FormInput(
              label: tr(context, 'email'),
              hint: tr(context, 'emailHint'),
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              validator: _validateEmail,
            ),
            const SizedBox(height: 15),
            FormInput(
              label: tr(context, 'password'),
              hint: tr(context, 'passwordHint'),
              controller: _passwordController,
              obscureText: _hidePassword,
              onToggleVisibility: () => setState(() => _hidePassword = !_hidePassword),
              validator: _validatePassword,
            ),
            const SizedBox(height: 15),
            FormInput(
              label: tr(context, 'confirmPassword'),
              hint: tr(context, 'confirmPasswordHint'),
              controller: _confirmPasswordController,
              obscureText: _hideConfirmPassword,
              onToggleVisibility: () => setState(() => _hideConfirmPassword = !_hideConfirmPassword),
              validator: (value) {
                if ((value ?? '').isEmpty) return tr(context, 'required');
                if (value != _passwordController.text) return tr(context, 'passwordMismatch');
                return null;
              },
            ),
            const SizedBox(height: 13),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F9FF),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr(context, 'passwordRequirements'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 7),
                  _RequirementRow(text: tr(context, 'passwordMin')),
                  _RequirementRow(text: tr(context, 'passwordUpper')),
                  _RequirementRow(text: tr(context, 'passwordSpecial')),
                ],
              ),
            ),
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
                Text(tr(context, 'alreadyAccount'), style: const TextStyle(color: AppColors.mutedText, fontSize: 12)),
                TextButton(
                  onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
                  ),
                  child: Text(tr(context, 'signIn'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ],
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
          const Text('•  ', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800)),
          Expanded(child: Text(text, style: const TextStyle(color: AppColors.mutedText, fontSize: 11.5, height: 1.35))),
        ],
      ),
    );
  }
}
