import 'package:flutter/material.dart';

import 'app_format.dart';

/// One confirmation dialog for every destructive action in the app.
///
/// Some screens asked before deleting and some did not, so the same tap could
/// lose data on one screen and be reversible on the next.
Future<bool> appConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final bool? result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(appText(dialogContext, 'Cancel', 'إلغاء')),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}
