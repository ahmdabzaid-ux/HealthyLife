import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app/app_palette.dart';

/// A line in the log for a failure the user does not need to hear about.
///
/// Every failure in the app is either shown to the user or written here, so a
/// problem can be found later instead of disappearing into an empty catch.
class AppLog {
  AppLog._();

  static void warn(String where, [Object? error]) {
    // Release builds keep nothing in the device log.
    if (!kDebugMode) return;
    debugPrint('[HealthyLife] $where failed${error == null ? '' : ': $error'}');
  }
}

/// One clear message for an operation the user started and that did not work.
///
/// The message is shown as a snackbar with a retry action, so the user knows
/// what happened and can try again instead of the tap doing nothing.
class AppFeedback {
  AppFeedback._();

  /// A short bar that confirms something was saved.
  ///
  /// It rises from the bottom in the app's own colours with a green check, so a
  /// save reads as done without a dialog. [actionLabel] adds the action the app
  /// already offers there, such as undo.
  static void saved(
    BuildContext context, {
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    savedIn(
      ScaffoldMessenger.maybeOf(context),
      palette: context.palette,
      message: message,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  /// The same bar on a messenger the caller holds.
  ///
  /// A screen that closes itself right after saving uses this, so the bar lands
  /// on the screen underneath instead of going away with the one that saved.
  static void savedIn(
    ScaffoldMessengerState? messenger, {
    required AppPalette palette,
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: <Widget>[
            Icon(Icons.check_circle_rounded, color: palette.green, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: palette.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: palette.elevated,
        behavior: SnackBarBehavior.floating,
        elevation: 3,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: BorderSide(color: palette.border),
        ),
        duration: const Duration(seconds: 3),
        action: onAction == null || actionLabel == null
            ? null
            : SnackBarAction(
                label: actionLabel,
                textColor: palette.accent,
                onPressed: onAction,
              ),
      ),
    );
  }

  static void failure(
    BuildContext context, {
    required String message,
    VoidCallback? onRetry,
    String retryLabel = 'إعادة المحاولة',
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final bool isArabic = Localizations.localeOf(context).languageCode == 'ar';
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        action: onRetry == null
            ? null
            : SnackBarAction(
                label: isArabic ? retryLabel : 'Try again',
                onPressed: onRetry,
              ),
      ),
    );
  }
}
