import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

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
