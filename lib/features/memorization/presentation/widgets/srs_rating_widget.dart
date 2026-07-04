import 'package:flutter/material.dart';

import 'package:paedia/features/memorization/domain/srs_scheduler.dart';

/// Self-rating widget after completing chunk drills.
class SrsRatingWidget extends StatelessWidget {
  const SrsRatingWidget({
    super.key,
    required this.onRated,
    this.suggested,
  });

  final ValueChanged<SrsRating> onRated;
  final SrsRating? suggested;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'How well did you know this?',
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _RatingChip(
                  label: 'Again',
                  rating: SrsRating.again,
                  color: theme.colorScheme.errorContainer,
                  onSelected: onRated,
                  highlighted: suggested == SrsRating.again,
                ),
                _RatingChip(
                  label: 'Hard',
                  rating: SrsRating.hard,
                  color: theme.colorScheme.tertiaryContainer,
                  onSelected: onRated,
                  highlighted: suggested == SrsRating.hard,
                ),
                _RatingChip(
                  label: 'Good',
                  rating: SrsRating.good,
                  color: theme.colorScheme.primaryContainer,
                  onSelected: onRated,
                  highlighted: suggested == SrsRating.good,
                ),
                _RatingChip(
                  label: 'Easy',
                  rating: SrsRating.easy,
                  color: theme.colorScheme.secondaryContainer,
                  onSelected: onRated,
                  highlighted: suggested == SrsRating.easy,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RatingChip extends StatelessWidget {
  const _RatingChip({
    required this.label,
    required this.rating,
    required this.color,
    required this.onSelected,
    this.highlighted = false,
  });

  final String label;
  final SrsRating rating;
  final Color color;
  final ValueChanged<SrsRating> onSelected;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(label),
      backgroundColor: color,
      side: highlighted
          ? BorderSide(color: Theme.of(context).colorScheme.primary, width: 2)
          : null,
      onPressed: () => onSelected(rating),
    );
  }
}
