import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../../services/repositories.dart';
import '../../services/water_repository.dart';
import '../../services/reminders/notification_preferences.dart';
import '../../services/reminders/reminder_coordinator.dart';
import '../../services/reminders/reminder_scheduler.dart';
import '../../app/app_palette.dart';
import '../../app/app_strings.dart';
import '../../widgets/app_page_header.dart';

/// HealthyLife notification preferences.
///
/// Water reminders are delivered on the device: the switch here and the one in
/// the water module write the same stored value, and [ReminderCoordinator]
/// schedules or cancels the notifications.
///
/// Activity, workout, sleep and meal reminders need content from the account
/// server (which workout day, which meal plan, the sleep goal), so they are
/// shown as unavailable instead of pretending to work.
class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  final WaterRepository _water = createWaterRepository();

  NotificationPreferences _preferences = NotificationPreferences.defaults;
  bool _waterEnabled = false;
  List<String> _waterTimes = const <String>[];
  bool _isLoading = true;

  bool get _isArabic =>
      Localizations.localeOf(context).languageCode.toLowerCase() == 'ar';

  String _text(String en, String ar) => _isArabic ? ar : en;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final preferences = await NotificationPreferences.load();
    final waterEnabled = await _water.getRemindersEnabled();
    final waterTimes = await _water.getReminderTimes();
    if (!mounted) return;
    setState(() {
      _preferences = preferences;
      _waterEnabled = waterEnabled;
      _waterTimes = waterTimes;
      _isLoading = false;
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Future<void> _afterChange({bool askedForPermission = false}) async {
    if (askedForPermission) {
      final granted = await ReminderScheduler.instance.requestPermission();
      if (!granted && mounted) {
        _showMessage(
          tr(context, 'notificationsAreTurnedOffForThisAppInTheSystemSettings'),
        );
      }
    }
    await ReminderCoordinator.sync(waterRepository: _water);
    await _load();
  }

  Future<void> _setGeneral(bool value) async {
    await NotificationPreferences.setGeneral(value);
    await _afterChange(askedForPermission: value);
  }

  Future<void> _setSound(bool value) async {
    await NotificationPreferences.setSound(value);
    await _afterChange();
  }

  Future<void> _setVibration(bool value) async {
    await NotificationPreferences.setVibration(value);
    await _afterChange();
  }

  Future<void> _setWater(bool value) async {
    await _water.setRemindersEnabled(value);
    await _afterChange(askedForPermission: value);
  }

  String get _waterSubtitle {
    if (!_preferences.generalEnabled) {
      return tr(context, 'pausedUntilGeneralNotificationsAreOn');
    }
    if (!_waterEnabled) {
      return tr(context, 'off');
    }
    if (_waterTimes.isEmpty) {
      return tr(context, 'on');
    }
    return _text(
      'Every day at ${_waterTimes.join(', ')}',
      'كل يوم الساعة ${_waterTimes.join('، ')}',
    );
  }

  @override
  Widget build(BuildContext context) {
    watchAppPalette(context);

    final isArabic = _isArabic;
    final generalEnabled = _preferences.generalEnabled;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: appPalette.surface,
        appBar: AppPageHeader(title: tr(context, 'notificationSettings')),
        body: SafeArea(
          top: false,
          child: _isLoading
              ? Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColors.primary,
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 14, 20),
                  children: [
                    _toggleRow(
                      title: tr(context, 'generalNotification'),
                      subtitle: tr(context, 'turnAllRemindersOnOrOff'),
                      value: generalEnabled,
                      onChanged: _setGeneral,
                    ),
                    _toggleRow(
                      title: tr(context, 'sound'),
                      subtitle: tr(context, 'playASoundWithEachReminder'),
                      value: _preferences.soundEnabled,
                      enabled: generalEnabled,
                      onChanged: _setSound,
                    ),
                    _toggleRow(
                      title: tr(context, 'vibration'),
                      subtitle: tr(context, 'vibrateWithEachReminder'),
                      value: _preferences.vibrationEnabled,
                      enabled: generalEnabled,
                      onChanged: _setVibration,
                    ),
                    const SizedBox(height: 10),
                    _toggleRow(
                      title: tr(context, 'waterReminders'),
                      subtitle: _waterSubtitle,
                      value: _waterEnabled,
                      enabled: generalEnabled,
                      onChanged: _setWater,
                    ),
                    _unavailableRow(title: tr(context, 'activityReminders')),
                    _unavailableRow(title: tr(context, 'workoutReminders')),
                    _unavailableRow(title: tr(context, 'sleepReminders')),
                    _unavailableRow(title: tr(context, 'mealReminders')),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _toggleRow({
    required String title,
    required String subtitle,
    required bool value,
    required Future<void> Function(bool) onChanged,
    bool enabled = true,
  }) {
    return _row(
      title: title,
      subtitle: subtitle,
      value: value,
      isEnabled: enabled,
      onChanged: onChanged,
    );
  }

  Widget _unavailableRow({required String title}) {
    return _row(
      title: title,
      subtitle: tr(
        context,
        'needsTheAccountServerTurnsOnOnceAccountsAreConnected',
      ),
      value: false,
      isEnabled: false,
      onChanged: null,
    );
  }

  Widget _row({
    required String title,
    required String subtitle,
    required bool value,
    required bool isEnabled,
    required Future<void> Function(bool)? onChanged,
  }) {
    final active = isEnabled && onChanged != null;
    // The whole row is the target, not just the switch: 48 high and easy to
    // hit with a thumb.
    return InkWell(
      onTap: active ? () => onChanged(!value) : null,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(vertical: 2),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: active ? AppColors.text : AppColors.mutedText,
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 56,
                height: 48,
                child: Center(
                  child: Transform(
                    transform: Matrix4.diagonal3Values(0.86, 0.86, 1),
                    alignment: _isArabic
                        ? Alignment.centerLeft
                        : Alignment.centerRight,
                    // Paint smaller, but keep a full-size touch target.
                    transformHitTests: false,
                    child: Switch(
                      value: value,
                      onChanged: active
                          ? (newValue) => onChanged(newValue)
                          : null,
                      thumbColor: WidgetStatePropertyAll<Color>(
                        appPalette.surface,
                      ),
                      trackColor: WidgetStateProperty.resolveWith<Color?>((
                        states,
                      ) {
                        if (!active) return appPalette.border;
                        if (states.contains(WidgetState.selected)) {
                          return AppColors.primary;
                        }
                        return appPalette.border;
                      }),
                      trackOutlineColor: const WidgetStatePropertyAll<Color>(
                        Colors.transparent,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
