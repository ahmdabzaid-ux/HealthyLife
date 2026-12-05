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
    final double progress = goalMl == null || goalMl! <= 0 ? 0.0 : (consumedMl / goalMl!).clamp(0.0, 1.0).toDouble();
    final percent = goalMl == null ? '—' : '${(progress * 100).round()}%';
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
              value: goalMl == null ? 0 : progress,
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
              RichText(
                text: TextSpan(
                  style: const TextStyle(color: waterText, fontSize: 26, fontWeight: FontWeight.w800),
                  children: <InlineSpan>[
                    TextSpan(text: _liters(consumedMl)),
                    const TextSpan(text: ' / ', style: TextStyle(color: waterMuted, fontWeight: FontWeight.w500)),
                    TextSpan(text: goalMl == null ? '—' : _liters(goalMl!)),
                    const TextSpan(text: ' L', style: TextStyle(fontSize: 15, color: waterMuted, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              const SizedBox(height: 7),
              Text(percent, style: const TextStyle(color: waterBlue, fontWeight: FontWeight.w800, fontSize: 15)),
            ],
          ),
        ],
      ),
    );
  }

  static String _liters(int ml) => _litersValue(ml);
  static String _litersValue(int ml) {
    final value = ml / 1000;
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toStringAsFixed(1);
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

Future<void> showWaterInfo(BuildContext context, String message) async {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
}
