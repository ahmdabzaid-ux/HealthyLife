import 'package:flutter/material.dart';

import '../app/app_palette.dart';

/// The one top bar every screen uses.
///
/// Before this, each section drew its own: the title sat in the middle on one
/// screen and on the start edge on another, the back arrow changed icon and
/// colour, and a screen with a description used a two-line title of its own.
/// Here the title is always on the start edge with one style, there is one back
/// arrow, and a description goes in [subtitle] so it keeps the same shape.
class AppPageHeader extends StatelessWidget implements PreferredSizeWidget {
  const AppPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const <Widget>[],
    this.onBack,
    this.showBack = true,
    this.leading,
  });

  /// The screen title. A plain [String] keeps one text style across the app.
  final String title;

  /// Optional second line under the title, for a screen that needs to say what
  /// it is for. It draws in the same style everywhere it is used.
  final String? subtitle;

  /// Icons on the trailing side. Every one of them carries a tooltip.
  final List<Widget> actions;

  /// What the back arrow does. Defaults to popping the route.
  final VoidCallback? onBack;

  /// False on a screen that is a root tab and has nothing to go back to.
  final bool showBack;

  /// An avatar or another leading widget that replaces the back arrow.
  final Widget? leading;

  static const double _subtitleHeight = 19;

  @override
  Size get preferredSize => Size.fromHeight(
    kToolbarHeight + (subtitle == null ? 0 : _subtitleHeight),
  );

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final bool isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final Widget? leadingWidget =
        leading ??
        (showBack
            ? IconButton(
                tooltip: isArabic ? 'رجوع' : 'Back',
                onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_rounded),
                color: palette.text,
              )
            : null);

    return AppBar(
      backgroundColor: palette.background,
      surfaceTintColor: Colors.transparent,
      foregroundColor: palette.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      automaticallyImplyLeading: false,
      leading: leadingWidget,
      titleSpacing: leadingWidget == null ? 20 : 0,
      title: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: palette.text,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (subtitle != null)
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.muted,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
        ],
      ),
      actions: <Widget>[
        ...actions,
        const SizedBox(width: 8),
      ],
    );
  }
}

/// A small empty state: an icon, one line, and the one thing to do next.
///
/// The screens used to greet a new account with a large empty card that said
/// nothing about what to do. This stays small enough to read as a hint.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.detail,
    this.actionLabel,
    this.onAction,
    this.color,
  });

  final IconData icon;

  /// One sentence. It says what is missing, not how the app is built.
  final String message;

  /// An optional second line of explanation, kept short.
  final String? detail;

  final String? actionLabel;
  final VoidCallback? onAction;

  /// The tint for the icon. Defaults to the brand blue.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final Color tint = color ?? palette.accent;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Row(
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: palette.tint(tint),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 20, color: tint),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  message,
                  style: TextStyle(
                    color: palette.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
                if (detail != null) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    detail!,
                    style: TextStyle(
                      color: palette.muted,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (actionLabel != null && onAction != null) ...<Widget>[
            const SizedBox(width: 8),
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: tint,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                minimumSize: const Size(0, 40),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                actionLabel!,
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The one add action of a screen, in the same place every time.
///
/// Nutrition, water and sleep each offered adding in a different shape: an icon
/// inside a card header, an outlined button in the body, and a filled button at
/// the end of a sheet. This is the single way in.
class AppAddButton extends StatelessWidget {
  const AppAddButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.add_rounded,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;

    return FloatingActionButton.extended(
      onPressed: onPressed,
      backgroundColor: palette.primary,
      foregroundColor: palette.onPrimary,
      elevation: 2,
      tooltip: label,
      icon: Icon(icon, size: 20),
      label: Text(
        label,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      ),
    );
  }
}
