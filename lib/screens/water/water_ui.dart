import 'package:flutter/material.dart';

const Color waterBlue = Color(0xFF245BFF);
const Color waterBackground = Color(0xFFF7F9FC);
const Color waterText = Color(0xFF172033);
const Color waterMuted = Color(0xFF75819A);
const Color waterLine = Color(0xFFE4EBF7);
const Color waterPaleBlue = Color(0xFFEDF3FF);

ThemeData waterTheme() => ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: waterBackground,
      colorScheme: ColorScheme.fromSeed(seedColor: waterBlue).copyWith(
        primary: waterBlue,
        surface: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: waterBackground,
        foregroundColor: waterText,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: waterText,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: waterPaleBlue,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: waterLine),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: waterBlue, width: 1.5),
        ),
      ),
    );

/// Picks the Arabic string when the app is in Arabic, the English one otherwise.
String waterTextFor(BuildContext context, String en, String ar) =>
    Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

bool waterIsArabic(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ar';

/// Wraps a number + unit so right-to-left text keeps the digits in order.
///
/// Without the isolate markers an Arabic paragraph reorders "2 L per day" to
/// "L per day 2" and "500 ml" to "ml 500". U+2066 (LRI) ... U+2069 (PDI)
/// keeps the run left-to-right inside the surrounding RTL text.
String waterLtr(String value) => '\u2066$value\u2069';

String _litersValue(int amountMl) {
  final double value = amountMl / 1000;
  if (value == value.roundToDouble()) return value.toInt().toString();
  return value.toStringAsFixed(1);
}

/// "250 ml" / "250 مل" below one litre, "1.5 L" / "1.5 لتر" above it.
String waterAmountText(BuildContext context, int amountMl) {
  final bool arabic = waterIsArabic(context);
  final String unit = arabic ? 'مل' : 'ml';
  final String literUnit = arabic ? 'لتر' : 'L';
  if (amountMl >= 1000) return waterLtr('${_litersValue(amountMl)} $literUnit');
  return waterLtr('$amountMl $unit');
}

/// "2 L" / "2 لتر", always in litres.
String waterLitersText(BuildContext context, int amountMl) {
  final String literUnit = waterIsArabic(context) ? 'لتر' : 'L';
  return waterLtr('${_litersValue(amountMl)} $literUnit');
}

/// The progress-ring caption, e.g. "1.2 / 2 لتر" or "1.2 / 2 L".
String waterProgressText(BuildContext context, int consumedMl, int? goalMl) {
  final String literUnit = waterIsArabic(context) ? 'لتر' : 'L';
  final String goal = goalMl == null || goalMl <= 0 ? '—' : _litersValue(goalMl);
  return waterLtr('${_litersValue(consumedMl)} / $goal $literUnit');
}

const List<String> _waterArabicMonths = <String>[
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

const List<String> _waterEnglishMonths = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String waterDateText(BuildContext context, DateTime date) {
  if (waterIsArabic(context)) {
    return '${date.day} ${_waterArabicMonths[date.month - 1]} ${date.year}';
  }
  return '${_waterEnglishMonths[date.month - 1]} ${date.day}, ${date.year}';
}

/// Month + year for the history header, e.g. "ديسمبر 2026" or "Dec 2026".
String waterMonthText(BuildContext context, DateTime month) {
  final String name = waterIsArabic(context)
      ? _waterArabicMonths[month.month - 1]
      : _waterEnglishMonths[month.month - 1];
  return '$name ${month.year}';
}

String waterTimeText(BuildContext context, DateTime dateTime) {
  final int hour = dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;
  final String minute = dateTime.minute.toString().padLeft(2, '0');
  final String period = waterIsArabic(context)
      ? (dateTime.hour >= 12 ? 'م' : 'ص')
      : (dateTime.hour >= 12 ? 'PM' : 'AM');
  return waterLtr('$hour:$minute $period');
}

/// Short weekday labels, Sunday first.
List<String> waterWeekdayLabels(BuildContext context, {bool singleLetter = false}) {
  if (waterIsArabic(context)) {
    return singleLetter
        ? const <String>['ح', 'ن', 'ث', 'ر', 'خ', 'ج', 'س']
        : const <String>['أحد', 'اثن', 'ثلا', 'أرب', 'خمي', 'جمع', 'سبت'];
  }
  return singleLetter
      ? const <String>['S', 'M', 'T', 'W', 'T', 'F', 'S']
      : const <String>['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
}

class WaterCard extends StatelessWidget {
  const WaterCard({super.key, required this.child, this.padding = const EdgeInsets.all(16)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: waterLine.withValues(alpha: 0.75)),
          boxShadow: const <BoxShadow>[
            BoxShadow(color: Color(0x080E2B5C), blurRadius: 18, offset: Offset(0, 5)),
          ],
        ),
        child: child,
      );
}

class WaterPrimaryButton extends StatelessWidget {
  const WaterPrimaryButton({super.key, required this.label, required this.onPressed, this.icon});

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
          label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          style: FilledButton.styleFrom(
            backgroundColor: waterBlue,
            disabledBackgroundColor: waterBlue.withValues(alpha: 0.4),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          ),
        ),
      );
}

class WaterSectionTitle extends StatelessWidget {
  const WaterSectionTitle(this.title, {super.key, this.actionLabel, this.onAction});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(
        children: <Widget>[
          Expanded(
            child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: waterText)),
          ),
          if (actionLabel != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!, style: const TextStyle(color: waterBlue, fontWeight: FontWeight.w700))),
        ],
      );
}

class WaterProgressRing extends StatelessWidget {
  const WaterProgressRing({super.key, required this.consumedMl, required this.goalMl, this.size = 205});

  final int consumedMl;
  final int? goalMl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final bool hasGoal = goalMl != null && goalMl! > 0;
    // The arc stops at a full circle, but the percentage keeps counting so a
    // day over the goal reads 150%, not 100%.
    final double arc = hasGoal ? (consumedMl / goalMl!).clamp(0.0, 1.0).toDouble() : 0.0;
    final int? percentValue = hasGoal ? (consumedMl / goalMl! * 100).round() : null;
    final String percent = percentValue == null ? '—' : waterLtr('$percentValue%');
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: hasGoal ? arc : 0,
              strokeWidth: 12,
              strokeCap: StrokeCap.round,
              backgroundColor: const Color(0xFFE5EEFF),
              valueColor: const AlwaysStoppedAnimation<Color>(waterBlue),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.water_drop_rounded, size: 38, color: waterBlue),
              const SizedBox(height: 8),
              Text(
                waterProgressText(context, consumedMl, goalMl),
                textAlign: TextAlign.center,
                style: const TextStyle(color: waterText, fontSize: 26, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 7),
              Text(percent, style: const TextStyle(color: waterBlue, fontWeight: FontWeight.w800, fontSize: 15)),
            ],
          ),
        ],
      ),
    );
  }
}

class WaterEntryIcon extends StatelessWidget {
  const WaterEntryIcon({super.key, this.size = 42});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: waterPaleBlue, borderRadius: BorderRadius.circular(13)),
        child: const Icon(Icons.water_drop_outlined, color: waterBlue),
      );
}

/// A [ListTile] that keeps its ink splash and background.
///
/// [WaterCard] paints a decorated [Container], which hides the tile's ink
/// because the tile paints on the nearest Material ancestor. Flutter reports
/// "ListTile background color or ink splashes may be invisible" in debug for
/// every row. A transparent Material around the tile keeps the ripple on top.
class WaterTile extends StatelessWidget {
  const WaterTile({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Material(type: MaterialType.transparency, child: child);
}

Future<void> showWaterInfo(BuildContext context, String message) async {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
}
