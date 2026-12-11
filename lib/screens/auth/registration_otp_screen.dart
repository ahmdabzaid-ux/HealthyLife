import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_palette.dart';
import '../../app/app_strings.dart';
import '../../app/app_theme.dart';
import '../../services/app_feedback.dart';
import '../../services/auth_service.dart';
import '../../widgets/app_widgets.dart';
import '../common/app_format.dart';

/// The second half of signing up: the six-digit code the server emailed.
///
/// The register call creates the account but leaves it unusable until this code
/// is confirmed, so the sign-up screen opens this one instead of ending. A
/// confirmed code signs the account in, and [onVerified] takes over from there:
/// the sign-up screen finishes its own work (the profile details the user
/// typed, the onboarding form) exactly as it does for a one-step sign-up.
class RegistrationOtpScreen extends StatefulWidget {
  const RegistrationOtpScreen({
    super.key,
    required this.email,
    required this.onVerified,
  });

  /// The address the code went to. It is shown on the screen so the user knows
  /// which inbox to open, and it is the address sent back with the code.
  final String email;

  /// Called once the code is confirmed and the account is signed in.
  final Future<void> Function() onVerified;

  /// How long the resend control waits before it offers a new code. The code
  /// itself lives ten minutes on the server; this only keeps one impatient tap
  /// from sending a second mail on top of the first.
  static const Duration resendCooldown = Duration(seconds: 60);

  /// How many digits the code has, and the most the field accepts.
  static const int codeLength = 6;

  @override
  State<RegistrationOtpScreen> createState() => _RegistrationOtpScreenState();
}

class _RegistrationOtpScreenState extends State<RegistrationOtpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();

  Timer? _countdown;
  int _secondsLeft = RegistrationOtpScreen.resendCooldown.inSeconds;
  bool _isVerifying = false;
  bool _isResending = false;
  String? _errorMessage;
  String? _noticeMessage;

  @override
  void initState() {
    super.initState();
    // The sign-up itself just sent a code, so the control counts down before
    // it offers another one.
    _startCountdown();
  }

  @override
  void dispose() {
    _countdown?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _countdown?.cancel();
    _secondsLeft = RegistrationOtpScreen.resendCooldown.inSeconds;
    _countdown = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _secondsLeft -= 1;
        if (_secondsLeft <= 0) {
          _secondsLeft = 0;
          timer.cancel();
        }
      });
    });
  }

  /// The waiting time as "0:59", in the Latin digits the rest of the app uses.
  String get _countdownText {
    final String clock =
        '${_secondsLeft ~/ 60}:${(_secondsLeft % 60).toString().padLeft(2, '0')}';
    return trArgs(context, 'resendCodeIn', <String>[clock]);
  }

  Future<void> _verify() async {
    // The keyboard's done key and the button can both ask while the first
    // answer is still on its way.
    if (_isVerifying) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _errorMessage = null;
      _noticeMessage = null;
    });
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isVerifying = true);
    try {
      final AuthResult result = await AuthService.instance
          .verifyRegistrationOtp(
            email: widget.email,
            otp: appLatinDigits(_codeController.text).trim(),
          );
      if (!mounted) return;

      if (!result.ok) {
        setState(() {
          _errorMessage = result.message ?? tr(context, 'codeRejected');
        });
        return;
      }

      // The code was accepted and the account is signed in from here. A
      // failure in the hand-over is not a wrong code, so it is not reported as
      // one: the user is told what actually happened and what to do next.
      try {
        await widget.onVerified();
      } catch (error) {
        AppLog.warn('registration code', error);
        if (mounted) {
          setState(() {
            _errorMessage = tr(context, 'accountConfirmedButSetupFailed');
          });
        }
      }
    } catch (error) {
      AppLog.warn('registration code', error);
      if (mounted) {
        setState(() => _errorMessage = tr(context, 'codeRejected'));
      }
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  Future<void> _resend() async {
    if (_secondsLeft > 0 || _isResending) return;
    setState(() {
      _isResending = true;
      _errorMessage = null;
      _noticeMessage = null;
    });

    try {
      final AuthResult result = await AuthService.instance
          .resendRegistrationOtp(email: widget.email);
      if (!mounted) return;

      if (result.ok) {
        _startCountdown();
        setState(() {
          _noticeMessage = result.message ?? tr(context, 'codeResent');
        });
      } else {
        setState(() {
          _errorMessage = result.message ?? tr(context, 'resendFailed');
        });
      }
    } catch (error) {
      AppLog.warn('registration code', error);
      if (mounted) {
        setState(() => _errorMessage = tr(context, 'resendFailed'));
      }
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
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
                tr(context, 'verifyEmail'),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontSize: 24,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                trArgs(context, 'verifyEmailSentTo', <String>[widget.email]),
                style: TextStyle(color: AppColors.mutedText, height: 1.45),
              ),
              const SizedBox(height: 7),
              Text(
                tr(context, 'verifyEmailValidFor'),
                style: TextStyle(color: AppColors.mutedText, height: 1.45),
              ),
              const SizedBox(height: 27),
              FormInput(
                label: tr(context, 'verificationCode'),
                hint: tr(context, 'verificationCodeHint'),
                controller: _codeController,
                keyboardType: TextInputType.number,
                textDirection: TextDirection.ltr,
                autofillHints: const [AutofillHints.oneTimeCode],
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _verify(),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                    RegExp(r'[0-9\u0660-\u0669]'),
                  ),
                  LengthLimitingTextInputFormatter(
                    RegistrationOtpScreen.codeLength,
                  ),
                ],
                validator: (value) {
                  final String code = appLatinDigits(value ?? '').trim();
                  if (code.length != RegistrationOtpScreen.codeLength) {
                    return tr(context, 'enterVerificationCode');
                  }
                  return null;
                },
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
              if (_noticeMessage != null) ...[
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _noticeMessage!,
                    style: TextStyle(color: AppColors.success, fontSize: 13),
                  ),
                ),
              ],
              const SizedBox(height: 22),
              PrimaryButton(
                label: tr(context, 'verifyCode'),
                isLoading: _isVerifying,
                onPressed: _verify,
              ),
              const SizedBox(height: 14),
              TextButton(
                onPressed: _secondsLeft > 0 || _isResending ? null : _resend,
                child: Text(
                  _secondsLeft > 0
                      ? _countdownText
                      : tr(context, 'resendCode'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
