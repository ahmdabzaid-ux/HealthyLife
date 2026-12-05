import 'package:flutter/material.dart';

import '../../models/sleep_record.dart';

const Color sleepBlue = Color(0xFF245BFF);
const Color sleepBackground = Color(0xFFF7F9FC);
const Color sleepText = Color(0xFF172033);
const Color sleepMuted = Color(0xFF75819A);
const Color sleepBorder = Color(0xFFE4EBF7);
const Color sleepPaleBlue = Color(0xFFEDF3FF);

String sleepTextFor(BuildContext context, String en, String ar) =>
    Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

String sleepLocalizedDate(BuildContext context, DateTime value) {
  if (Localizations.localeOf(context).languageCode != 'ar') {
    return sleepFormatDate(value);
  }
  const months = <String>[
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];
  return '${value.day} ${months[value.month - 1]} ${value.year}';
}

/// Clock time in the current language, so Arabic reads "7:00 ص" instead of
/// "7:00 AM".
String sleepLocalizedTime(BuildContext context, DateTime value) =>
    TimeOfDay.fromDateTime(value).format(context);

/// Duration in words: "7h 30m" in English, "7 ساعات و30 دقيقة" in Arabic.
String sleepLocalizedDuration(BuildContext context, int totalMinutes) {
  if (Localizations.localeOf(context).languageCode != 'ar') {
    return sleepFormatDuration(totalMinutes);
  }
  if (totalMinutes <= 0) return '0 دقيقة';
  final int hours = totalMinutes ~/ 60;
  final int minutes = totalMinutes % 60;
  if (hours == 0) return _arabicMinutes(minutes);
  if (minutes == 0) return _arabicHours(hours);
  return '${_arabicHours(hours)} و${_arabicMinutes(minutes)}';
}

/// Compact duration for the large numbers: "7h 30m" / "7 س 30 د".
String sleepLocalizedDurationShort(BuildContext context, int totalMinutes) {
  if (Localizations.localeOf(context).languageCode != 'ar') {
    return sleepFormatDuration(totalMinutes);
  }
  if (totalMinutes <= 0) return '0 د';
  final int hours = totalMinutes ~/ 60;
  final int minutes = totalMinutes % 60;
  if (hours == 0) return '$minutes د';
  if (minutes == 0) return '$hours س';
  return '$hours س $minutes د';
}

String _arabicHours(int hours) {
  if (hours == 1) return 'ساعة واحدة';
  if (hours == 2) return 'ساعتان';
  if (hours >= 3 && hours <= 10) return '$hours ساعات';
  return '$hours ساعة';
}

String _arabicMinutes(int minutes) {
  if (minutes == 1) return 'دقيقة واحدة';
  if (minutes == 2) return 'دقيقتان';
  if (minutes >= 3 && minutes <= 10) return '$minutes دقائق';
  return '$minutes دقيقة';
}

/// Text direction for user notes: Latin notes read left to right even inside
/// the Arabic interface.
TextDirection? sleepNotesDirection(String text) {
  final int latin = text.indexOf(RegExp(r'[A-Za-z]'));
  final int arabic = text.indexOf(RegExp(r'[\u0600-\u06FF]'));
  if (latin == -1 && arabic == -1) return null;
  if (arabic == -1) return TextDirection.ltr;
  if (latin == -1) return TextDirection.rtl;
  return latin < arabic ? TextDirection.ltr : TextDirection.rtl;
}

/// "3 saved records" / "3 سجلات محفوظة", with Arabic number agreement.
String sleepLocalizedRecordCount(BuildContext context, int count) {
  if (Localizations.localeOf(context).languageCode != 'ar') {
    return '$count saved ${count == 1 ? 'record' : 'records'}';
  }
  if (count == 0) return 'لا توجد سجلات محفوظة';
  if (count == 1) return 'سجل واحد محفوظ';
  if (count == 2) return 'سجلان محفوظان';
  if (count <= 10) return '$count سجلات محفوظة';
  return '$count سجلًا محفوظًا';
}

String sleepQualityText(BuildContext context, SleepQuality quality) {
  switch (quality) {
    case SleepQuality.excellent:
      return sleepTextFor(context, 'Excellent', 'ممتاز');
    case SleepQuality.good:
      return sleepTextFor(context, 'Good', 'جيد');
    case SleepQuality.fair:
      return sleepTextFor(context, 'Fair', 'متوسط');
    case SleepQuality.poor:
      return sleepTextFor(context, 'Poor', 'ضعيف');
  }
}

Color sleepQualityColor(SleepQuality quality) {
  switch (quality) {
    case SleepQuality.excellent:
      return const Color(0xFF168A4A);
    case SleepQuality.good:
      return const Color(0xFF28A85A);
    case SleepQuality.fair:
      return const Color(0xFFE89A16);
    case SleepQuality.poor:
      return const Color(0xFFE34242);
  }
}

IconData sleepQualityIcon(SleepQuality quality) {
  switch (quality) {
    case SleepQuality.excellent:
      return Icons.sentiment_very_satisfied_rounded;
    case SleepQuality.good:
      return Icons.sentiment_satisfied_rounded;
    case SleepQuality.fair:
      return Icons.sentiment_neutral_rounded;
    case SleepQuality.poor:
      return Icons.sentiment_dissatisfied_rounded;
  }
}

ThemeData sleepTheme() => ThemeData(
  useMaterial3: true,
  scaffoldBackgroundColor: sleepBackground,
  colorScheme: ColorScheme.fromSeed(seedColor: sleepBlue)
      .copyWith(primary: sleepBlue, surface: Colors.white),
  appBarTheme: const AppBarTheme(
    backgroundColor: sleepBackground,
    foregroundColor: sleepText,
    elevation: 0,
    centerTitle: false,
    titleTextStyle: TextStyle(
      color: sleepText,
      fontSize: 20,
      fontWeight: FontWeight.w800,
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: sleepBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: sleepBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: sleepBlue, width: 1.5),
    ),
  ),
  snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
);

class SleepCard extends StatelessWidget {
  const SleepCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: sleepBorder.withValues(alpha: 0.8)),
      boxShadow: const <BoxShadow>[
        BoxShadow(
          color: Color(0x080E2B5C),
          blurRadius: 18,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: child,
  );
}

class SleepPrimaryButton extends StatelessWidget {
  const SleepPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 52,
    child: FilledButton.icon(
      onPressed: onPressed,
      icon: icon == null ? const SizedBox.shrink() : Icon(icon),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
      style: FilledButton.styleFrom(
        backgroundColor: sleepBlue,
        foregroundColor: Colors.white,
        disabledBackgroundColor: sleepBlue.withValues(alpha: 0.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
    ),
  );
}

class SleepSectionTitle extends StatelessWidget {
  const SleepSectionTitle(
    this.title, {
    super.key,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      Expanded(
        child: Text(
          title,
          style: const TextStyle(
            color: sleepText,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      if (actionLabel != null)
        TextButton(
          onPressed: onAction,
          child: Text(
            actionLabel!,
            style: const TextStyle(
              color: sleepBlue,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
    ],
  );
}

class SleepIconTile extends StatelessWidget {
  const SleepIconTile({super.key, required this.icon, this.size = 44});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: sleepPaleBlue,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Icon(icon, color: sleepBlue, size: size * 0.53),
  );
}

class SleepQualityBadge extends StatelessWidget {
  const SleepQualityBadge({super.key, required this.quality});

  final SleepQuality quality;

  @override
  Widget build(BuildContext context) {
    final color = sleepQualityColor(quality);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(sleepQualityIcon(quality), color: color, size: 15),
          const SizedBox(width: 6),
          Text(
            sleepQualityText(context, quality),
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class SleepHeroHeader extends StatelessWidget {
  const SleepHeroHeader({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(12, topInset + 4, 20, 26),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[Color(0xFF438DEB), Color(0xFF245BFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Stack(
        children: <Widget>[
          PositionedDirectional(
            end: 4,
            top: 8,
            child: Icon(
              Icons.nights_stay_rounded,
              size: 88,
              color: Colors.white.withValues(alpha: 0.17),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  IconButton(
  tooltip: sleepTextFor(
    context,
    'Back to Home',
    'العودة للرئيسية',
  ),
  onPressed: onBack ?? () => Navigator.of(context).maybePop(),
  icon: const Icon(
    Icons.arrow_back,
    color: Colors.white,
    size: 24,
  ),
),
                  const Spacer(),
                  Icon(
                    Icons.nightlight_round,
                    color: Colors.white.withValues(alpha: 0.9),
                    size: 21,
                  ),
                ],
              ),
              const SizedBox(height: 13),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  const Icon(
                    Icons.nights_stay_rounded,
                    color: Colors.white,
                    size: 53,
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          sleepTextFor(context, 'Sleep', 'النوم'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          sleepTextFor(
                            context,
                            'Track your sleep and build healthier habits',
                            'تابع نومك وابنِ عادات صحية أفضل',
                          ),
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.94),
                            fontSize: 12,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class SleepEmptyState extends StatelessWidget {
  const SleepEmptyState({
    super.key,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Column(
    children: <Widget>[
      Container(
        width: 62,
        height: 62,
        decoration: const BoxDecoration(
          color: sleepPaleBlue,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.nights_stay_rounded,
          color: sleepBlue,
          size: 31,
        ),
      ),
      const SizedBox(height: 12),
      Text(
        title,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: sleepText,
          fontSize: 15,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 6),
      Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(color: sleepMuted, fontSize: 12, height: 1.5),
      ),
      if (actionLabel != null) ...<Widget>[
        const SizedBox(height: 14),
        OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
      ],
    ],
  );
}
