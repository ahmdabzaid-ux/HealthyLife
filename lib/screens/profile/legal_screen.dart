import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../../app/app_palette.dart';

/// Settings > Privacy & Terms.
class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    String text(String en, String ar) => isArabic ? ar : en;

    final sections = <List<String>>[
      [
        text('Privacy', 'الخصوصية'),
        text(
          'Your profile and health data are stored on this device only. '
              'Nothing is sent to a server today. Deleting your account from '
              'Settings removes everything that account stored on this device.',
          'بياناتك الشخصية وبياناتك الصحية محفوظة على هذا الجهاز فقط. '
              'لا يُرسَل أي شيء إلى أي خادم حالياً. حذف الحساب من الإعدادات '
              'يحذف كل ما خزّنه هذا الحساب على الجهاز.',
        ),
      ],
      [
        text('Notifications', 'الإشعارات'),
        text(
          'Reminders are scheduled on your device. You can turn them off at '
              'any time from Settings, and the app asks for the system '
              'notification permission the first time you enable one.',
          'تُضبط التذكيرات على جهازك، ويمكنك إيقافها في أي وقت من الإعدادات، '
              'والتطبيق يطلب إذن الإشعارات من النظام أول مرة تفعّل تذكير.',
        ),
      ],
      [
        text('Terms', 'الشروط'),
        text(
          'HealthyLife is a personal tracking app. It does not give medical '
              'advice or replace a doctor. Talk to a specialist before changing '
              'your training, food or sleep based on what the app shows.',
          'HealthyLife تطبيق لمتابعة عاداتك الشخصية. لا يقدم نصيحة طبية '
              'وليس بديلاً عن الطبيب. استشر مختصاً قبل تغيير تمرينك أو طعامك '
              'أو نومك بناءً على ما يعرضه التطبيق.',
        ),
      ],
      [
        text('Your data', 'بياناتك'),
        text(
          'You can change or delete your account data from Settings at any '
              'time. When the account server is connected, the same actions '
              'will also apply to your account on the server.',
          'تقدر تعدّل أو تحذف بيانات حسابك من الإعدادات في أي وقت. '
              'عند اتصال الخادم، ستُطبَّق الإجراءات نفسها على حسابك على الخادم أيضاً.',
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
            text('Privacy & Terms', 'الخصوصية والشروط'),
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
