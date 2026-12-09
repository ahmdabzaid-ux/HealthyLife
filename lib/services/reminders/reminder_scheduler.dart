import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../app_feedback.dart';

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
/// flutter_local_notifications, fully offline.
///
/// THE BACKEND CONTRACT (see `services/api/api_routes.dart`): reminders that
/// need the server arrive over the SignalR hub at `/hubs/notifications`,
/// authenticated with the same JWT as the rest of the API. To use it, write
/// `PushReminderScheduler implements ReminderScheduler`, assign it to
/// [ReminderScheduler.instance] in `main()`, and forward the hub's events to
/// it; nothing else changes.
abstract class ReminderScheduler {
  static ReminderScheduler instance = LocalReminderScheduler();

  Future<void> init();

  /// Replaces every scheduled reminder with [reminders].
  Future<void> replaceAll(List<DailyReminder> reminders);

  /// Cancels everything this app scheduled, for sign-out and account deletion.
  Future<void> cancelAll();

  /// Asks the OS for permission. Returns false when it is refused or
  /// unsupported (web, tests).
  Future<bool> requestPermission();

  /// False when the platform refused to initialise (no plugin, bad timezone
  /// database). Callers can then tell the user instead of silently scheduling
  /// nothing.
  bool get isAvailable;
}

class LocalReminderScheduler implements ReminderScheduler {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  /// Notification ids this app owns. The scheduler only ever cancels inside
  /// this range, so it cannot wipe notifications posted by anything else.
  static const int _firstId = 100;
  static const int _lastId = 199;

  Future<void>? _initializing;
  bool _ready = false;
  bool _permissionRequested = false;

  @override
  bool get isAvailable => _ready;

  @override
  Future<void> init() {
    if (_ready) return Future<void>.value();
    return _initializing ??= _init();
  }

  Future<void> _init() async {
    if (kIsWeb) return;
    try {
      tz_data.initializeTimeZones();
      try {
        final name = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(name.identifier));
      } catch (error) {
        AppLog.warn('lib/services/reminders/reminder_scheduler.dart', error);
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
      if (kDebugMode) {
        debugPrint('Reminder scheduler unavailable: $error');
      }
      _initializing = null;
    }
  }

  @override
  Future<bool> requestPermission() async {
    await init();
    if (!_ready) return false;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        if (_permissionRequested) {
          // Re-read the state: the user can revoke the permission in the
          // system settings after granting it here.
          return await android.areNotificationsEnabled() ?? false;
        }
        _permissionRequested = true;
        return await android.requestNotificationsPermission() ?? false;
      }
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (ios != null) {
        _permissionRequested = true;
        return await ios.requestPermissions(alert: true, sound: true) ?? false;
      }
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Notification permission request failed: $error');
      }
    }
    return false;
  }

  @override
  Future<void> cancelAll() async {
    await init();
    if (!_ready) return;
    await _plugin.cancelAll();
  }

  @override
  Future<void> replaceAll(List<DailyReminder> reminders) async {
    await init();
    if (!_ready) return;
    for (var id = _firstId; id <= _lastId; id++) {
      await _plugin.cancel(id: id);
    }
    var notificationId = _firstId;
    for (final reminder in reminders) {
      for (final time in reminder.times) {
        if (notificationId > _lastId) break;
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
            id: notificationId,
            title: reminder.title,
            body: reminder.body,
            scheduledDate: _nextInstanceOf(hour, minute),
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            matchDateTimeComponents: DateTimeComponents.time,
          );
          notificationId++;
        } catch (error) {
          if (kDebugMode) {
            debugPrint('Could not schedule reminder $notificationId: $error');
          }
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
