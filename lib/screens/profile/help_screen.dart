import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../../app/app_palette.dart';
import '../../widgets/app_page_header.dart';
import '../../app/app_strings.dart';

/// Profile > Help. Real answers about where the data lives and what still
/// needs the account server.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final sections = <List<String>>[
      [
        tr(context, 'whereYourDataLives'),
        tr(
          context,
          'yourProfileWaterNutritionSleepAndWorkoutRecordsAreStoredOnThisDeviceOnlyThereIsNoServerCopySoThereIsNoAutomaticBackupUninstallingTheAppRemovesThem',
        ),
      ],
      [
        tr(context, 'reminders'),
        tr(
          context,
          'remindersAreScheduledOnYourDeviceAndNeedTheSystemNotificationPermissionToArriveYouCanTurnThemOffAtAnyTimeFromSettings',
        ),
      ],
      [
        tr(context, 'yourAccount'),
        tr(
          context,
          'youCanDeleteYourAccountAndEverythingItStoredFromSettingsAccount',
        ),
      ],
      [
        tr(context, 'notAvailableYet'),
        tr(
          context,
          'foodSearchCardioWorkoutsAndTheExerciseAssistantNeedTheAccountServerTheyWillWorkHereOnceItIsConnected',
        ),
      ],
    ];

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: appPalette.surface,
        appBar: AppPageHeader(title: tr(context, 'help')),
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
