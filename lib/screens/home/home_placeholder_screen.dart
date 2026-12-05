import 'package:flutter/material.dart';

import '../../app/app_strings.dart';
import '../../app/app_theme.dart';
import '../../widgets/app_widgets.dart';
import '../auth/login_screen.dart';

/// Temporary destination to verify onboarding navigation.
/// Replace this screen when the team provides the real Home design.
class HomePlaceholderScreen extends StatelessWidget {
  const HomePlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPageLayout(
      showBackButton: false,
      showBrand: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 25),
          Text(
            tr(context, 'homeTitle'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.pageBackground,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              tr(context, 'homePlaceholder'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.mutedText, height: 1.45),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            tr(context, 'demoNotice'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.mutedText, fontSize: 11, height: 1.4),
          ),
          const SizedBox(height: 25),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false,
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(46),
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: Text(tr(context, 'signOut')),
          ),
        ],
      ),
    );
  }
}
