import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/app_locale.dart';
import '../app/app_strings.dart';
import '../screens/common/app_format.dart';
import '../app/app_theme.dart';
import '../app/app_palette.dart';

class AppPageLayout extends StatelessWidget {
  const AppPageLayout({
    super.key,
    required this.child,
    this.title = '',
    this.showBackButton = true,
    this.showBrand = false,
    this.maxWidth = 440,
  });

  final Widget child;
  final String title;
  final bool showBackButton;
  final bool showBrand;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);
    return Scaffold(
      backgroundColor: appPalette.surface,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(22, 10, 22, 26),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          if (showBackButton)
                            IconButton(
                              tooltip: MaterialLocalizations.of(context)
                                  .backButtonTooltip,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 48,
                              ),
                              onPressed: () {
                                if (Navigator.of(context).canPop()) {
                                  Navigator.of(context).pop();
                                }
                              },
                              icon: Icon(
                                Icons.arrow_back,
                                color: AppColors.primary,
                              ),
                            ),
                          if (title.isNotEmpty)
                            Expanded(
                              child: Text(
                                title,
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            )
                          else
                            const Spacer(),
                          Tooltip(
                            message: tr(context, 'language'),
                            child: TextButton(
                              onPressed: AppLocale.toggle,
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                              ),
                              child: Text(
                                appIsArabic(context) ? 'ع | EN' : 'EN | ع',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (showBrand) ...[
                        const SizedBox(height: 8),
                        const AppBrand(),
                        const SizedBox(height: 22),
                      ] else
                        const SizedBox(height: 12),
                      child,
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

class AppBrand extends StatelessWidget {
  const AppBrand({super.key, this.showTagline = false});

  final bool showTagline;

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 39,
              height: 39,
              decoration: BoxDecoration(
                color: appPalette.tintBlue,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                Icons.add,
                size: 31,
                color: AppColors.primary,
                weight: 800,
              ),
            ),
            const SizedBox(width: 9),
            RichText(
              text: TextSpan(
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.7,
                ),
                children: [
                  TextSpan(
                    text: 'Healthy',
                    style: TextStyle(color: AppColors.text),
                  ),
                  TextSpan(
                    text: 'Life',
                    style: TextStyle(color: AppColors.primary),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (showTagline) ...[
          const SizedBox(height: 9),
          Text(
            tr(context, 'tagline'),
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.mutedText, fontSize: 13),
          ),
        ],
      ],
    );
  }
}

class FormInput extends StatelessWidget {
  const FormInput({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    this.validator,
    this.keyboardType,
    this.obscureText = false,
    this.onToggleVisibility,
    this.readOnly = false,
    this.onTap,
    this.suffixText,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.textInputAction,
    this.onFieldSubmitted,
    this.inputFormatters,
    this.textDirection,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final bool obscureText;
  final VoidCallback? onToggleVisibility;
  final bool readOnly;
  final VoidCallback? onTap;
  final String? suffixText;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onFieldSubmitted;
  final List<TextInputFormatter>? inputFormatters;

  /// Left-to-right when the field holds a number with a sign or a code, such as
  /// a phone number: in an Arabic layout "+201013540817" would otherwise draw
  /// the plus at the end. Phone fields get it without asking.
  final TextDirection? textDirection;

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 7),
        TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: keyboardType,
          obscureText: obscureText,
          // The keyboard must not learn or suggest a password.
          autocorrect: !obscureText,
          enableSuggestions: !obscureText,
          readOnly: readOnly,
          onTap: onTap,
          textCapitalization: textCapitalization,
          textDirection:
              textDirection ??
              (keyboardType == TextInputType.phone ? TextDirection.ltr : null),
          autofillHints: autofillHints,
          textInputAction: textInputAction,
          onFieldSubmitted: onFieldSubmitted,
          inputFormatters: inputFormatters,
          decoration: InputDecoration(
            hintText: hint,
            suffixText: suffixText,
            suffixStyle: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
            suffixIcon: onToggleVisibility == null
                ? null
                : IconButton(
                    onPressed: onToggleVisibility,
                    tooltip: tr(
                      context,
                      obscureText ? 'showPassword' : 'hidePassword',
                    ),
                    icon: Icon(
                      obscureText
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20,
                      color: AppColors.mutedText,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        child: isLoading
            ? SizedBox(
                width: 21,
                height: 21,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: appPalette.surface,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label),
                  if (icon != null) ...[
                    const SizedBox(width: 8),
                    Icon(icon, size: 18),
                  ],
                ],
              ),
      ),
    );
  }
}

class SectionHeading extends StatelessWidget {
  const SectionHeading({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(5),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ],
    );
  }
}

void showAppMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
