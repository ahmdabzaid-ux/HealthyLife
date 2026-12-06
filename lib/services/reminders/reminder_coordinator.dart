import '../../app/app_locale.dart';
import '../local_water_repository.dart';
import '../water_repository.dart';
import 'notification_preferences.dart';
import 'reminder_scheduler.dart';

/// Turns the stored switches into the reminders the OS actually schedules.
///
/// Both the Settings screen and the water module call this after a change, so
/// there is one place that decides what gets scheduled.
///
/// It reads preferences through the current account scope, so it must only run
/// while an account is signed in. `main()` and the auth service call it that
/// way; running it with no account would read the guest defaults and cancel the
/// reminders of the account that owns them.
class ReminderCoordinator {
  ReminderCoordinator._();

  static Future<void> sync({WaterRepository? waterRepository}) async {
    final prefs = await NotificationPreferences.load();
    if (!prefs.generalEnabled) {
      await ReminderScheduler.instance.replaceAll(const <DailyReminder>[]);
      return;
    }

    final water = waterRepository ?? LocalWaterRepository();
    final reminders = <DailyReminder>[];
    if (await water.getRemindersEnabled()) {
      final isArabic =
          AppLocale.current.value.languageCode.toLowerCase() == 'ar';
      reminders.add(
        DailyReminder(
          id: 'water',
          title: isArabic ? 'وقت شرب المياه' : 'Time to drink water',
          body: isArabic
              ? 'اشرب كوباية مية عشان تكمّل هدفك النهاردة.'
              : 'Drink a glass of water to keep today on track.',
          times: await water.getReminderTimes(),
          playSound: prefs.soundEnabled,
          enableVibration: prefs.vibrationEnabled,
        ),
      );
    }

    await ReminderScheduler.instance.replaceAll(reminders);
  }
}
