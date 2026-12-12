import 'package:flutter/material.dart';

import '../../app/app_palette.dart';
import '../../app/app_strings.dart';

/// The bell that opens the inbox, with the number of unread notifications on
/// its corner. Nothing is drawn when there is nothing unread, so a quiet
/// account has a plain bell.
class NotificationBellButton extends StatelessWidget {
  const NotificationBellButton({
    super.key,
    required this.unreadCount,
    required this.onPressed,
  });

  final int unreadCount;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = appPalette;
    final String label = unreadCount > 9 ? '9+' : '$unreadCount';
    return IconButton(
      tooltip: tr(context, 'notifications'),
      onPressed: onPressed,
      icon: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Icon(Icons.notifications_none_rounded, color: palette.text, size: 27),
          if (unreadCount > 0)
            PositionedDirectional(
              top: -6,
              start: 12,
              child: Container(
                constraints: const BoxConstraints(minWidth: 18),
                height: 18,
                padding: const EdgeInsetsDirectional.fromSTEB(4, 0, 4, 0),
                decoration: BoxDecoration(
                  color: palette.red,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: palette.background, width: 1.5),
                ),
                alignment: Alignment.center,
                child: Text(
                  label,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
