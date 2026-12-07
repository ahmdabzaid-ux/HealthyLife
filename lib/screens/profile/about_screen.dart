import 'package:flutter/material.dart';

import '../../app/app_info.dart';
import '../../app/app_theme.dart';
import '../../app/app_palette.dart';

/// Settings > About: what the app is and which version is installed.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    String text(String en, String ar) => isArabic ? ar : en;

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
          leading: IconButton(
            tooltip: text('Back', 'رجوع'),
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          ),
          title: Text(
            text('About', 'عن التطبيق'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        body: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            children: [
              Text(
                AppInfo.name,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${text('Version', 'الإصدار')} ${AppInfo.version}',
                style: TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                text(AppInfo.descriptionEn, AppInfo.descriptionAr),
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                text(
                  'Accounts and health data are stored on this device. '
                      'Connecting the account server is the next step.',
                  'الحساب وبياناتك الصحية محفوظين على هذا الجهاز. '
                      'الخطوة الجاية ربط السيرفر.',
                ),
                style: TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 12.5,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
