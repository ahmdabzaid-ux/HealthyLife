import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/app_theme.dart';

/// HealthyLife notification preferences.
///
/// This screen persists the eight preference switches locally. Actual delivery
/// of reminders (scheduling notifications, sound, and vibration) must later be
/// connected to the app's notification service and OS permission flow.
class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  static const String _generalKey =
      'healthylife_notification_general_enabled';
  static const String _soundKey = 'healthylife_notification_sound_enabled';
  static const String _vibrationKey =
      'healthylife_notification_vibration_enabled';
  static const String _waterKey = 'healthylife_water_reminders_enabled';
  static const String _activityKey = 'healthylife_activity_reminders_enabled';
  static const String _workoutKey = 'healthylife_workout_reminders_enabled';
  static const String _sleepKey = 'healthylife_sleep_reminders_enabled';
  static const String _mealKey = 'healthylife_meal_reminders_enabled';

  static const Map<String, bool> _defaultSettings = <String, bool>{
    _generalKey: true,
    _soundKey: true,
    _vibrationKey: false,
    _waterKey: false,
    _activityKey: false,
    _workoutKey: false,
    _sleepKey: false,
    _mealKey: false,
  };

  Map<String, bool> _settings = Map<String, bool>.from(_defaultSettings);
  bool _isLoading = true;

  bool get _isArabic =>
      Localizations.localeOf(context).languageCode.toLowerCase() == 'ar';

  String _text(String en, String ar) => _isArabic ? ar : en;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final loadedSettings = <String, bool>{
        for (final entry in _defaultSettings.entries)
          entry.key: preferences.getBool(entry.key) ?? entry.value,
      };

      if (!mounted) return;
      setState(() {
        _settings = loadedSettings;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage(
        _text(
          'Could not load notification preferences. Default values are shown.',
          'تعذر تحميل تفضيلات الإشعارات. يتم عرض القيم الافتراضية.',
        ),
      );
    }
  }

  Future<void> _updateSetting(String key, bool value) async {
    final generalEnabled = _settings[_generalKey] ?? true;
    if (key != _generalKey && !generalEnabled) return;

    final previousValue = _settings[key] ?? false;
    if (previousValue == value) return;

    setState(() {
      _settings[key] = value;
    });

    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setBool(key, value);
      if (!saved && mounted) {
        setState(() => _settings[key] = previousValue);
        _showMessage(
          _text(
            'Could not save this preference. Please try again.',
            'تعذر حفظ هذا الاختيار. حاول مرة أخرى.',
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _settings[key] = previousValue);
      _showMessage(
        _text(
          'Could not save this preference. Please try again.',
          'تعذر حفظ هذا الاختيار. حاول مرة أخرى.',
        ),
      );
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Widget _buildToggleRow({
    required String key,
    required String titleEn,
    required String titleAr,
    bool enabled = true,
  }) {
    final isEnabled = enabled &&
        (key == _generalKey || (_settings[_generalKey] ?? true));
    final value = _settings[key] ?? _defaultSettings[key] ?? false;

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: 2),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 38),
        child: Row(
          children: [
            Expanded(
              child: Text(
                _text(titleEn, titleAr),
                style: TextStyle(
                  color: isEnabled ? AppColors.text : AppColors.mutedText,
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Transform.scale(
              scale: 0.86,
              alignment: _isArabic
                  ? Alignment.centerLeft
                  : Alignment.centerRight,
              child: Switch(
                value: value,
                onChanged: isEnabled
                    ? (newValue) => _updateSetting(key, newValue)
                    : null,
                thumbColor: WidgetStateProperty.resolveWith<Color?>(
                  (states) => Colors.white,
                ),
                trackColor: WidgetStateProperty.resolveWith<Color?>(
                  (states) {
                    if (!isEnabled) return const Color(0xFFDDE4FA);
                    if (states.contains(WidgetState.selected)) {
                      return AppColors.primary;
                    }
                    return const Color(0xFFD0D7E8);
                  },
                ),
                trackOutlineColor:
                    const WidgetStatePropertyAll<Color>(Colors.transparent),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = _isArabic;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          foregroundColor: AppColors.primary,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          leading: IconButton(
            tooltip: _text('Back', 'رجوع'),
            onPressed: () => Navigator.of(context).maybePop(),
            icon: Icon(
              isArabic
                  ? Icons.arrow_forward_ios_rounded
                  : Icons.arrow_back_ios_new_rounded,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          title: Text(
            _text('Notification Setting', 'إعدادات الإشعارات'),
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        body: SafeArea(
          top: false,
          child: _isLoading
              ? const Center(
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
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    14,
                    10,
                    14,
                    20,
                  ),
                  children: [
                    _buildToggleRow(
                      key: _generalKey,
                      titleEn: 'General Notification',
                      titleAr: 'الإشعارات العامة',
                    ),
                    _buildToggleRow(
                      key: _soundKey,
                      titleEn: 'Sound',
                      titleAr: 'الصوت',
                    ),
                    _buildToggleRow(
                      key: _vibrationKey,
                      titleEn: 'Vibration',
                      titleAr: 'الاهتزاز',
                    ),
                    _buildToggleRow(
                      key: _waterKey,
                      titleEn: 'Water Reminders',
                      titleAr: 'تذكيرات شرب المياه',
                    ),
                    _buildToggleRow(
                      key: _activityKey,
                      titleEn: 'Activity Reminders',
                      titleAr: 'تذكيرات النشاط',
                    ),
                    _buildToggleRow(
                      key: _workoutKey,
                      titleEn: 'Workout Reminders',
                      titleAr: 'تذكيرات التمارين',
                    ),
                    _buildToggleRow(
                      key: _sleepKey,
                      titleEn: 'Sleep Reminders',
                      titleAr: 'تذكيرات النوم',
                    ),
                    _buildToggleRow(
                      key: _mealKey,
                      titleEn: 'Meal Reminders',
                      titleAr: 'تذكيرات الوجبات',
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
