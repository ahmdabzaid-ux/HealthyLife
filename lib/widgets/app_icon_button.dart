import 'package:flutter/material.dart';

/// One icon button shape for the whole app.
///
/// The touch target is always 48x48 while the icon keeps its own visual size,
/// so a small icon is still easy to hit.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.color,
    this.iconSize = 24,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? color;
  final double iconSize;

  /// The smallest touch target the app allows.
  static const double minSide = 48;

  /// The space left between two buttons that sit next to each other.
  static const double gap = 8;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    iconSize: iconSize,
    color: color,
    padding: EdgeInsets.zero,
    constraints: const BoxConstraints(minWidth: minSide, minHeight: minSide),
    style: IconButton.styleFrom(
      minimumSize: const Size(minSide, minSide),
      maximumSize: const Size(minSide, minSide),
      padding: EdgeInsets.zero,
      tapTargetSize: MaterialTapTargetSize.padded,
    ),
    icon: Icon(icon),
  );
}

/// Puts [gap] of space before a button so two neighbours are never closer than
/// eight pixels.
class AppIconButtonSpacer extends StatelessWidget {
  const AppIconButtonSpacer({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(start: AppIconButton.gap),
    child: child,
  );
}
