import 'package:flutter/material.dart';

import '../../app/app_strings.dart';
import '../../app/app_theme.dart';
import '../../services/app_feedback.dart';
import '../../services/auth_service.dart';
import '../../services/profile_store.dart';
import '../../widgets/app_widgets.dart';
import '../home/home_screen.dart';
import '../profile/personal_information_screen.dart';
import 'forgot_password_screen.dart';
import 'sign_up_screen.dart';
import '../../app/app_palette.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _rememberMe = false;
  bool _hidePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // A saved account that could not be restored is the reason the user is
    // back here, so say it once instead of leaving them guessing.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final issue = AuthService.instance.lastSessionIssue;
      if (issue == null) return;
      AuthService.instance.clearSessionIssue();
      final bool isArabic =
          Localizations.localeOf(context).languageCode == 'ar';
      setState(() {
        _errorMessage = isArabic
            ? 'تعذّر فتح الحساب المحفوظ على هذا الجهاز، فسجّل الدخول مرة أخرى.'
            : 'Your saved account could not be opened on this device, so please sign in again.';
      });
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
    _passwordController.dispose();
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

  /// Says why the sign-in is paused and for how long, instead of reporting a
  /// wrong password that the user did not enter.
  String _pausedMessage() {
    final int seconds = AuthService.instance.pauseRemaining.inSeconds < 1
        ? 1
        : AuthService.instance.pauseRemaining.inSeconds;
    final bool isArabic =
        Localizations.localeOf(context).languageCode == 'ar';
    return isArabic
        ? 'توقّف تسجيل الدخول مؤقتًا بعد عدة محاولات غير صحيحة. انتظر $seconds ثانية ثم حاول مرة أخرى.'
        : 'Sign-in is paused for a moment after several wrong attempts. Wait $seconds seconds and try again.';
  }

  Future<void> _signIn() async {
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final result = await AuthService.instance.signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        rememberMe: _rememberMe,
      );
      if (!mounted) return;

      if (!result.ok) {
        setState(() {
          _errorMessage = result.error == AuthError.tooManyAttempts
              ? _pausedMessage()
              : tr(context, 'invalidCredentials');
        });
        return;
      }

      final profileComplete = await ProfileStore.isComplete();
      if (!mounted) return;
      if (profileComplete) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const PersonalInformationScreen()),
        );
      }
    } catch (error) {
      AppLog.warn('sign in', error);
      if (mounted) {
        setState(() => _errorMessage = tr(context, 'signInFailed'));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    return AppPageLayout(
      showBackButton: false,
      showBrand: true,
      child: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tr(context, 'welcomeBack'),
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(fontSize: 24),
              ),
              const SizedBox(height: 7),
              Text(
                tr(context, 'welcomeMessage'),
                style: TextStyle(
                  color: AppColors.mutedText,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 25),
              FormInput(
                label: tr(context, 'email'),
                hint: tr(context, 'emailHint'),
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [
                  AutofillHints.username,
                  AutofillHints.email,
                ],
                textInputAction: TextInputAction.next,
                validator: _validateEmail,
              ),
              const SizedBox(height: 17),
              FormInput(
                label: tr(context, 'password'),
                hint: tr(context, 'passwordHint'),
                controller: _passwordController,
                obscureText: _hidePassword,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _signIn(),
                onToggleVisibility: () =>
                    setState(() => _hidePassword = !_hidePassword),
                validator: (value) {
                  if ((value ?? '').isEmpty) return tr(context, 'required');
                  return null;
                },
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 10),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(
                      color: AppColors.error,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 7),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ForgotPasswordScreen(),
                      ),
                    );
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 2,
                      vertical: 4,
                    ),
                  ),
                  child: Text(
                    tr(context, 'forgotPassword'),
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ),
              CheckboxListTile(
                value: _rememberMe,
                onChanged: (value) =>
                    setState(() => _rememberMe = value ?? false),
                contentPadding: EdgeInsets.zero,
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: AppColors.primary,
                title: Text(
                  tr(context, 'rememberMe'),
                  style: TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              PrimaryButton(
                label: tr(context, 'signIn'),
                isLoading: _isLoading,
                onPressed: _signIn,
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(child: Divider(color: AppColors.border)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 13),
                    child: Text(
                      tr(context, 'orDivider'),
                      style: TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(child: Divider(color: AppColors.border)),
                ],
              ),
              const SizedBox(height: 19),
              OutlinedButton.icon(
                onPressed: () =>
                    showAppMessage(context, tr(context, 'googleNotConnected')),
                icon: const Text(
                  'G',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF4285F4),
                  ),
                ),
                label: Text(tr(context, 'continueGoogle')),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(47),
                  foregroundColor: AppColors.text,
                  side: BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 23),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    tr(context, 'noAccount'),
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.mutedText,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SignUpScreen()),
                      );
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                    ),
                    child: Text(
                      tr(context, 'createAccount'),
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
