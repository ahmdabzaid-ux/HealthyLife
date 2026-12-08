import 'package:flutter/material.dart';

import '../../app/app_theme.dart';
import '../../app/app_palette.dart';
import '../../app/app_strings.dart';

/// The white rounded card every Progress section sits in.
BoxDecoration progressCardDecoration({Color? color}) => BoxDecoration(
  color: color ?? appPalette.surface,
  borderRadius: BorderRadius.circular(20),
  border: Border.all(color: AppColors.border),
);

/// A thin progress bar. The fill starts from the reading direction, so the
/// bar fills from the right in Arabic and from the left in English.
class ProgressTrack extends StatelessWidget {
  const ProgressTrack({
    super.key,
    required this.ratio,
    this.color,
    this.height = 9,
    this.background,
  });

  final double ratio;
  final Color? color;
  final double height;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final value = ratio.isNaN ? 0.0 : ratio.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: ColoredBox(color: background ?? appPalette.track),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FractionallySizedBox(
                widthFactor: value,
                child: SizedBox(
                  height: height,
                  child: ColoredBox(color: color ?? appPalette.primary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A horizontal row of period chips. It scrolls instead of squeezing six
/// labels into one line, and every chip is at least 44 logical pixels tall so
/// it is comfortable to tap.
class ProgressChips extends StatelessWidget {
  const ProgressChips({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
    required this.isArabic,
    this.padding = EdgeInsets.zero,
  });

  /// Each entry holds the Arabic label first and the English label second.
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  final bool isArabic;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        children: <Widget>[
          for (int i = 0; i < labels.length; i++)
            Padding(
              padding: EdgeInsetsDirectional.only(
                end: i == labels.length - 1 ? 0 : 8,
              ),
              child: _Chip(
                label: tr(context, labels[i]),
                active: i == index,
                onTap: () => onChanged(i),
              ),
            ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.active, required this.onTap});

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      child: Material(
        color: active ? AppColors.primary : appPalette.surface,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: active ? AppColors.primary : AppColors.border,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: active ? appPalette.onPrimary : AppColors.mutedText,
                fontSize: 13,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A section heading with an optional trailing action.
class ProgressSectionTitle extends StatelessWidget {
  const ProgressSectionTitle({
    super.key,
    required this.title,
    this.trailing,
    this.onTrailingTap,
  });

  final String title;
  final String? trailing;
  final VoidCallback? onTrailingTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 4,
          height: 15,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 7),
        Text(
          title,
          style: TextStyle(
            color: AppColors.text,
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const Spacer(),
        if (trailing != null)
          TextButton(
            onPressed: onTrailingTap,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              minimumSize: const Size(44, 44),
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: Text(
              trailing!,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
      ],
    );
  }
}

/// The rounded icon tile used at the top of a card or metric.
class ProgressIconBadge extends StatelessWidget {
  const ProgressIconBadge({
    super.key,
    required this.icon,
    required this.color,
    required this.background,
    this.size = 38,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(size * 0.34),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: size * 0.56, color: color),
    );
  }
}

/// A full-width row that opens another page, with the chevron pointing in the
/// reading direction.
class ProgressLinkTile extends StatelessWidget {
  const ProgressLinkTile({
    super.key,
    required this.icon,
    required this.label,
    required this.isArabic,
    this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final bool isArabic;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 46),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: progressCardDecoration(),
          child: Row(
            children: <Widget>[
              Icon(icon, size: 18, color: color ?? appPalette.accent),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(
                isArabic
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.mutedText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A small tinted label, used for a change or a goal state.
class ProgressPill extends StatelessWidget {
  const ProgressPill({
    super.key,
    required this.text,
    required this.color,
    required this.background,
  });

  final String text;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
