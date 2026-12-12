import 'package:flutter/widgets.dart';

import '../../app/app_strings.dart';
import '../../models/app_notification.dart';

/// The app's own wording for a notification.
///
/// The server writes its Arabic in the Egyptian dialect and the rest of the app
/// speaks Modern Standard Arabic, so the kinds whose text is fixed are written
/// here instead: water goal, water reminder, and finishing the day's plan.
///
/// The two kinds whose text carries the user's own data, a medicine name and a
/// dose, are written here too, in general words, because one voice matters more
/// than repeating the name: the notification opens the medical record, where
/// the medicine and its dose are. If the backend sends a Modern Standard Arabic
/// copy, or splits the vitals reminder into pressure and sugar, this table is
/// where the app picks it up.
///
/// The vitals reminder keeps the server's own title, because that is where the
/// pressure/sugar difference lives and the server already writes it in Modern
/// Standard Arabic ("تذكير بقياس الضغط" / "تذكير بقياس السكر"); its body is
/// written here.
const Map<String, List<String>> _titles = <String, List<String>>{
  'Water': <String>['notifWaterTitle'],
  'WaterReminder': <String>['notifWaterReminderTitle'],
  'Calories': <String>['notifCaloriesTitle'],
  'MedicationReminder': <String>['notifMedicationTitle'],
};

const Map<String, List<String>> _bodies = <String, List<String>>{
  'Water': <String>['notifWaterBody'],
  'WaterReminder': <String>['notifWaterReminderBody'],
  'Calories': <String>['notifCaloriesBody'],
  'VitalsReminder': <String>['notifVitalsBody'],
  'MedicationReminder': <String>['notifMedicationBody'],
};

bool _isArabic(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ar';

String notificationTitle(BuildContext context, AppNotification notification) {
  final List<String>? key = _titles[notification.type];
  if (key != null) return tr(context, key.first);
  // A kind this build does not know: the server's own words, in the language
  // the screen is in.
  if (!_isArabic(context)) {
    final String? english = notification.titleEn;
    if (english != null && english.trim().isNotEmpty) return english.trim();
  }
  return notification.title;
}

String notificationMessage(BuildContext context, AppNotification notification) {
  final List<String>? key = _bodies[notification.type];
  if (key != null) return tr(context, key.first);
  if (!_isArabic(context)) {
    final String? english = notification.messageEn;
    if (english != null && english.trim().isNotEmpty) return english.trim();
  }
  return notification.message;
}

/// "5 min ago", "Yesterday": short enough for a list row, and the same in both
/// languages through the string table.
String notificationAge(BuildContext context, DateTime createdAt, DateTime now) {
  final Duration age = now.difference(createdAt);
  if (age.inMinutes < 1) return trArgs(context, 'notifJustNow', <String>[]);
  if (age.inMinutes < 60) {
    return trArgs(context, 'notifMinutesAgo', <String>['${age.inMinutes}']);
  }
  if (age.inHours < 24) {
    return trArgs(context, 'notifHoursAgo', <String>['${age.inHours}']);
  }
  if (age.inDays == 1) return tr(context, 'notifYesterday');
  return trArgs(context, 'notifDaysAgo', <String>['${age.inDays}']);
}
