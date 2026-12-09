import 'package:flutter/material.dart';

import '../common/app_surface_card.dart';

import '../../app/app_palette.dart';
import '../common/app_format.dart';

/// The water section reads its colours from the theme's palette.
Color get waterBlue => appPalette.accent;
Color get waterBackground => appPalette.background;
Color get waterText => appPalette.text;
Color get waterMuted => appPalette.muted;
Color get waterLine => appPalette.border;
Color get waterPaleBlue => appPalette.tintBlue;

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
  final String goal = goalMl == null || goalMl <= 0
      ? '—'
      : _litersValue(goalMl);
  return waterLtr('${_litersValue(consumedMl)} / $goal $literUnit');
}

String waterDateText(BuildContext context, DateTime date) =>
    appFormatDate(context, date);

/// Month + year for the history header, e.g. "ديسمبر 2026" or "Dec 2026".
String waterMonthText(BuildContext context, DateTime month) =>
    '${appMonthName(context, month.month)} ${month.year}';

String waterTimeText(BuildContext context, DateTime dateTime) =>
    appTimeText(context, dateTime);

/// Short weekday labels, Sunday first.
List<String> waterWeekdayLabels(
  BuildContext context, {
  bool singleLetter = false,
}) {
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
  const WaterCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => AppSurfaceCard(
    padding: padding,
    borderColor: waterLine.withValues(alpha: 0.75),
    child: child,
  );
}

class WaterPrimaryButton extends StatelessWidget {
  const WaterPrimaryButton({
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
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      style: FilledButton.styleFrom(
        backgroundColor: appPalette.primary,
        disabledBackgroundColor: waterBlue.withValues(alpha: 0.4),
        foregroundColor: appPalette.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
    ),
  );
}

class WaterSectionTitle extends StatelessWidget {
  const WaterSectionTitle(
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
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: waterText,
          ),
        ),
      ),
      if (actionLabel != null)
        TextButton(
          onPressed: onAction,
          child: Text(
            actionLabel!,
            style: TextStyle(color: waterBlue, fontWeight: FontWeight.w700),
          ),
        ),
    ],
  );
}

/// The daily progress ring.
///
/// A new total glides in instead of jumping, so a quick add reads as the ring
/// filling and the caption counting up. The first frame shows the real total
/// straight away, so opening a day does not sweep from zero.
class WaterProgressRing extends StatefulWidget {
  const WaterProgressRing({
    super.key,
    required this.consumedMl,
    required this.goalMl,
    this.size = 205,
  });

  final int consumedMl;
  final int? goalMl;
  final double size;

  @override
  State<WaterProgressRing> createState() => _WaterProgressRingState();
}

class _WaterProgressRingState extends State<WaterProgressRing>
    with SingleTickerProviderStateMixin {
  /// Long enough to read as movement, short enough that the total is there
  /// before the user looks away.
  static const Duration _glide = Duration(milliseconds: 850);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _glide,
    value: 1,
  );
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  /// The totals the ring moves between: [_from] when the glide starts,
  /// [widget.consumedMl] when it ends.
  late double _from = widget.consumedMl.toDouble();
  late double _to = widget.consumedMl.toDouble();

  /// The total drawn right now, part way between the two during a glide.
  double get _shownMl => _from + (_to - _from) * _curve.value;

  @override
  void didUpdateWidget(WaterProgressRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.consumedMl == widget.consumedMl) return;
    _from = _shownMl;
    _to = widget.consumedMl.toDouble();
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      builder: (context, _) {
        final int consumedMl = _shownMl.round();
        final int? goalMl = widget.goalMl;
        final double size = widget.size;
        final bool hasGoal = goalMl != null && goalMl > 0;
        // The arc stops at a full circle, but the percentage keeps counting so
        // a day over the goal reads 150%, not 100%.
        final double arc = hasGoal
            ? (consumedMl / goalMl).clamp(0.0, 1.0).toDouble()
            : 0.0;
        final int? percentValue = hasGoal
            ? (consumedMl / goalMl * 100).round()
            : null;
        final String percent = percentValue == null
            ? '—'
            : waterLtr('$percentValue%');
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
                  backgroundColor: appPalette.tintBlue,
                  valueColor: AlwaysStoppedAnimation<Color>(waterBlue),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(Icons.water_drop_rounded, size: 38, color: waterBlue),
                  const SizedBox(height: 8),
                  Text(
                    waterProgressText(context, consumedMl, goalMl),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: waterText,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    percent,
                    style: TextStyle(
                      color: waterBlue,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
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
    decoration: BoxDecoration(
      color: waterPaleBlue,
      borderRadius: BorderRadius.circular(13),
    ),
    child: Icon(Icons.water_drop_outlined, color: waterBlue),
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
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
  );
}

/// The soft note block used on the water screens: an info icon beside a short
/// explanation. The line height differs slightly between screens, so it stays
/// a parameter.
class WaterInfoBox extends StatelessWidget {
  const WaterInfoBox({super.key, required this.text, this.lineHeight = 1.4});

  final String text;
  final double lineHeight;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: waterPaleBlue,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(Icons.info_outline_rounded, color: waterBlue),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: waterText,
              height: lineHeight,
              fontSize: 13,
            ),
          ),
        ),
      ],
    ),
  );
}
