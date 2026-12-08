import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../../app/app_palette.dart';

/// Profile > Help. Real answers about where the data lives and what still
/// needs the account server.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    String text(String en, String ar) => isArabic ? ar : en;

    final sections = <List<String>>[
      [
        text('Where your data lives', 'مكان بياناتك'),
        text(
          'Your profile, water, nutrition, sleep and workout records are '
              'stored on this device only. There is no server copy, so there '
              'is no automatic backup. Uninstalling the app removes them.',
          'بياناتك الشخصية وسجلات المياه والتغذية والنوم والتمارين محفوظة على '
              'هذا الجهاز فقط. لا توجد نسخة على أي خادم، فلا يوجد نسخ احتياطي تلقائي. '
              'حذف التطبيق يحذفها.',
        ),
      ],
      [
        text('Reminders', 'التذكيرات'),
        text(
          'Reminders are scheduled on your device and need the system '
              'notification permission to arrive. You can turn them off at any '
              'time from Settings.',
          'تُضبط التذكيرات على جهازك، وتحتاج إلى إذن الإشعارات من النظام لتصل. '
              'تقدر تقفلها في أي وقت من الإعدادات.',
        ),
      ],
      [
        text('Your account', 'حسابك'),
        text(
          'You can delete your account and everything it stored from '
              'Settings > Account.',
          'يمكنك حذف حسابك وكل ما حُفظ بسببه من الإعدادات > الحساب.',
        ),
      ],
      [
        text('Not available yet', 'غير متاح بعد'),
        text(
          'Food search, cardio workouts and the exercise assistant need the '
              'account server. They will work here once it is connected.',
          'بحث الأطعمة وتمارين الكارديو والمساعد الذكي تحتاج إلى الخادم. '
              'ستعمل هنا عند الاتصال.',
        ),
      ],
    ];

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
            text('Help', 'المساعدة'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        body: SafeArea(
          top: false,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            itemCount: sections.length,
            separatorBuilder: (_, _) => const SizedBox(height: 18),
            itemBuilder: (context, index) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sections[index][0],
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  sections[index][1],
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
      ),
    );
  }
}
