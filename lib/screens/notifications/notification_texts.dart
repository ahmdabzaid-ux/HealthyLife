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

/// The shape an Arabic count takes: one, the dual, three to ten with the
/// plural, then eleven and up back to the singular.
String _countKey(String stem, int count) {
  if (count == 1) return '${stem}One';
  if (count == 2) return '${stem}Two';
  if (count <= 10) return '${stem}Few';
  return '${stem}Many';
}

/// "5 min ago", "Yesterday": short enough for a list row, and the same in both
/// languages through the string table.
String notificationAge(BuildContext context, DateTime createdAt, DateTime now) {
  final Duration age = now.difference(createdAt);
  if (age.inMinutes < 1) return tr(context, 'notifJustNow');
  if (age.inMinutes < 60) {
    final int minutes = age.inMinutes;
    return trArgs(context, _countKey('notifMinutes', minutes), <String>[
      '$minutes',
    ]);
  }
  if (age.inHours < 24) {
    final int hours = age.inHours;
    return trArgs(context, _countKey('notifHours', hours), <String>['$hours']);
  }
  if (age.inDays == 1) return tr(context, 'notifYesterday');
  final int days = age.inDays;
  return trArgs(context, _countKey('notifDays', days), <String>['$days']);
}
