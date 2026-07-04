import 'package:flutter/material.dart';

import 'package:paedia/features/memorization/domain/drill_sequence.dart';
import 'package:paedia/features/memorization/domain/mastery_gating.dart';

/// Progress dots for multi-step chunk session.
class SessionStepIndicator extends StatelessWidget {
  const SessionStepIndicator({
    super.key,
    required this.steps,
    required this.currentIndex,
    this.chunkLabel,
  });

  final List<DrillType> steps;
  final int currentIndex;
  final String? chunkLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (chunkLabel != null)
          Text(chunkLabel!, style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < steps.length; i++) ...[
              if (i > 0)
                Expanded(
                  child: Container(
                    height: 2,
                    color: i <= currentIndex
                        ? theme.colorScheme.primary
                        : theme.colorScheme.outlineVariant,
                  ),
                ),
              Semantics(
                label:
                    'Step ${i + 1} of ${steps.length}: ${drillTypeLabel(steps[i])}',
                selected: i == currentIndex,
                child: Tooltip(
                  message: drillTypeLabel(steps[i]),
                  child: CircleAvatar(
                    radius: 14,
                    backgroundColor: i < currentIndex
                        ? theme.colorScheme.primary
                        : i == currentIndex
                            ? theme.colorScheme.primaryContainer
                            : theme.colorScheme.surfaceContainerHighest,
                    child: Text(
                      '${i + 1}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: i <= currentIndex
                            ? theme.colorScheme.onPrimaryContainer
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Text(
          drillTypeLabel(steps[currentIndex.clamp(0, steps.length - 1)]),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
