import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// A reminder the app repeats every day at the given local times.
class DailyReminder {
  const DailyReminder({
    required this.id,
    required this.title,
    required this.body,
    required this.times,
    required this.playSound,
    required this.enableVibration,
  });

  final String id;
  final String title;
  final String body;

  /// Local times in `HH:mm` form, the same format the water module stores.
  final List<String> times;
  final bool playSound;
  final bool enableVibration;
}

/// Reminder delivery seam.
///
/// Today [LocalReminderScheduler] delivers reminders on the device with
/// flutter_local_notifications, fully offline. When the backend exists and
/// reminders come from the server, add a `PushReminderScheduler implements
/// ReminderScheduler`, assign it to [ReminderScheduler.instance] in `main()`,
/// and send the server's schedule to it; nothing else changes.
abstract class ReminderScheduler {
  static ReminderScheduler instance = LocalReminderScheduler();

  Future<void> init();

  /// Replaces every scheduled reminder with [reminders].
  Future<void> replaceAll(List<DailyReminder> reminders);

  /// Asks the OS for permission. Returns false when it is refused or
  /// unsupported (web, tests).
  Future<bool> requestPermission();
}

class LocalReminderScheduler implements ReminderScheduler {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;
  bool _permissionRequested = false;

  @override
  Future<void> init() async {
    if (kIsWeb) return;
    try {
      tz_data.initializeTimeZones();
      try {
        final name = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(name.identifier));
      } catch (_) {
        // Keep the default location when the device zone cannot be read.
      }
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _ready = true;
    } catch (error) {
      debugPrint('Reminder scheduler unavailable: $error');
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (!_ready) return false;
    if (_permissionRequested) return true;
    _permissionRequested = true;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        return await android.requestNotificationsPermission() ?? false;
      }
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (ios != null) {
        return await ios.requestPermissions(alert: true, sound: true) ?? false;
      }
    } catch (error) {
      debugPrint('Notification permission request failed: $error');
    }
    return false;
  }

  @override
  Future<void> replaceAll(List<DailyReminder> reminders) async {
    if (!_ready) return;
    await _plugin.cancelAll();
    var notificationId = 100;
    for (final reminder in reminders) {
      for (final time in reminder.times) {
        final parts = time.split(':');
        final hour = int.tryParse(parts.first) ?? 9;
        final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
        final details = NotificationDetails(
          android: AndroidNotificationDetails(
            'healthylife_${reminder.id}',
            reminder.title,
            channelDescription: reminder.body,
            importance: Importance.high,
            priority: Priority.high,
            playSound: reminder.playSound,
            enableVibration: reminder.enableVibration,
          ),
          iOS: DarwinNotificationDetails(
            presentSound: reminder.playSound,
            presentBadge: false,
          ),
        );
        try {
          await _plugin.zonedSchedule(
            id: notificationId++,
            title: reminder.title,
            body: reminder.body,
            scheduledDate: _nextInstanceOf(hour, minute),
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            matchDateTimeComponents: DateTimeComponents.time,
          );
        } catch (error) {
          debugPrint('Could not schedule reminder $notificationId: $error');
        }
      }
    }
  }

  tz.TZDateTime _nextInstanceOf(int hour, int minute) {
    final now = DateTime.now();
    var next = DateTime(now.year, now.month, now.day, hour, minute);
    if (!next.isAfter(now)) {
      next = next.add(const Duration(days: 1));
    }
    return tz.TZDateTime.from(next, tz.local);
  }
}
