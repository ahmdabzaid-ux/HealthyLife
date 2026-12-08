import 'package:flutter/material.dart';

import '../app/app_palette.dart';
import 'app_icon_button.dart';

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
            ? AppIconButton(
                tooltip: isArabic ? 'رجوع' : 'Back',
                onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                icon: Icons.arrow_back_rounded,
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
        for (final Widget action in actions)
          AppIconButtonSpacer(child: action),
        const SizedBox(width: 8),
      ],
    );
  }
}
