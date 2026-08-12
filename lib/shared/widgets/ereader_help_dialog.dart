import 'package:flutter/material.dart';

/// Instructions for sending a Paedia PDF to an e-reader (Kindle, etc.).
Future<void> showEreaderHelpDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) {
      final theme = Theme.of(context);
      return AlertDialog(
        title: const Text('Send to an e-reader'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'After exporting a PDF, you can read it on a Kindle or other e-reader:',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              _Step(
                number: 1,
                text:
                    'Export today\'s or tomorrow\'s reflection as a PDF and save or share the file.',
              ),
              const _Step(
                number: 2,
                text:
                    'Email the PDF to your Kindle Send-to-Kindle address (find it in the Kindle app under Settings → Your Account → Send-to-Kindle Email).',
              ),
              const _Step(
                number: 3,
                text:
                    'Alternatively, upload the PDF to cloud storage and open it on your e-reader, or transfer via USB from a computer.',
              ),
              const SizedBox(height: 12),
              Text(
                'Tip: Export tomorrow\'s reflection the evening before so it is ready on your device in the morning.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Got it'),
          ),
        ],
      );
    },
  );
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: theme.colorScheme.primaryContainer,
            child: Text(
              '$number',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
