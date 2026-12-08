import 'package:flutter/material.dart';

import '../../app/app_info.dart';
import '../../app/app_theme.dart';
import '../../app/app_palette.dart';
import '../../widgets/app_page_header.dart';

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
        appBar: AppPageHeader(
        title: text('About', 'عن التطبيق'),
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
                      'الخطوة التالية ربط الخادم.',
                ),
                style: TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 13,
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
