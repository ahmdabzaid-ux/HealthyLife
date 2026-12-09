import 'package:flutter/material.dart';

import '../app/app_palette.dart';
import '../app/app_theme_mode.dart';
import '../app/app_strings.dart';

/// Asks for Light / Dark / System and saves the answer.
///
/// The settings row and the icon in the top bar both open this, so the choice
/// is always the same three options in the same order.
Future<void> showThemeModePicker(BuildContext context) async {
  final palette = context.palette;

  final choice = await showDialog<ThemeMode>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: palette.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        tr(context, 'appearance'),
        style: TextStyle(color: palette.text, fontWeight: FontWeight.w800),
      ),
      contentPadding: const EdgeInsetsDirectional.fromSTEB(24, 6, 24, 6),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (final mode in const <ThemeMode>[
            ThemeMode.light,
            ThemeMode.dark,
            ThemeMode.system,
          ])
            _ThemeModeTile(
              mode: mode,
              label: AppThemeMode.label(context, mode),
              selected: AppThemeMode.current.value == mode,
              onTap: () => Navigator.of(dialogContext).pop(mode),
            ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(
            tr(context, 'cancel'),
            style: TextStyle(color: palette.muted),
          ),
        ),
      ],
    ),
  );

  if (choice == null) return;
  await AppThemeMode.set(choice);
}

/// The icon that opens the same choice from the top bar.
class ThemeModeButton extends StatelessWidget {
  const ThemeModeButton({super.key, this.size = 27, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppThemeMode.current,
      builder: (context, mode, _) => IconButton(
        tooltip: tr(context, 'theme_mode_picker_0'),
        onPressed: () => showThemeModePicker(context),
        visualDensity: VisualDensity.compact,
        icon: Icon(
          AppThemeMode.icon(mode),
          color: color ?? palette.text,
          size: size,
        ),
      ),
    );
  }
}

class _ThemeModeTile extends StatelessWidget {
  const _ThemeModeTile({
    required this.mode,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final ThemeMode mode;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: <Widget>[
            Icon(
              AppThemeMode.icon(mode),
              size: 20,
              color: selected ? palette.accent : palette.muted,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Row(
                children: <Widget>[
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: selected ? palette.accent : palette.text,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // The slot is always there, so the three labels line up the
                  // same way whether or not one of them is ticked.
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: selected
                        ? Icon(Icons.check, color: palette.accent, size: 18)
                        : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
