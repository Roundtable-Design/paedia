import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Copy/select audit notes (2026-06):
///
/// - [HtmlWidget] fragments HTML into many widgets; native drag-select is
///   unreliable on web and inconsistent on iOS/Android across block elements.
/// - Nested [SelectionArea] widgets (screen + section + HtmlContentView) made
///   selection worse; fixed by using a single screen-level SelectionArea and
///   explicit copy actions for HTML sections.
/// - Manual search snippets ([RichText]) were not selectable; copy buttons added.
/// - Expandable panel headers can compete with long-press on mobile; copy
///   buttons provide a tap target that avoids gesture conflicts.
Future<bool> copyTextToClipboard(String text) async {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return false;
  await Clipboard.setData(ClipboardData(text: trimmed));
  return true;
}

void showCopyConfirmation(
  BuildContext context, {
  String message = 'Copied to clipboard',
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
}

Future<void> copyAndConfirm(
  BuildContext context,
  String text, {
  String? successMessage,
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;

  final copied = await copyTextToClipboard(text);
  if (copied) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(successMessage ?? 'Copied to clipboard'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  } else {
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Nothing to copy'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
