import 'package:flutter/material.dart';

import '/shared/utils/copy_content.dart';

/// Subtle icon button that copies [text] to the system clipboard.
class CopyTextButton extends StatelessWidget {
  const CopyTextButton({
    super.key,
    required this.text,
    this.tooltip = 'Copy',
    this.successMessage,
    this.iconSize = 18,
  });

  final String text;
  final String tooltip;
  final String? successMessage;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      icon: Icon(
        Icons.copy_outlined,
        size: iconSize,
        color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
      ),
      onPressed: () async {
        await copyAndConfirm(
          context,
          text,
          successMessage: successMessage,
        );
      },
    );
  }
}

/// Section title row with an optional copy action.
class CopyableSectionHeader extends StatelessWidget {
  const CopyableSectionHeader({
    super.key,
    required this.title,
    required this.textToCopy,
    this.copyTooltip = 'Copy section',
  });

  final String title;
  final String textToCopy;
  final String copyTooltip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.15,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
        CopyTextButton(
          text: textToCopy,
          tooltip: copyTooltip,
          successMessage: 'Section copied',
        ),
      ],
    );
  }
}
