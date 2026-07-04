import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/presentation/memorization_providers.dart';
import 'package:paedia/shared/layout/readable_content_width.dart';

/// Visual heatmap of chunk mastery across the passage.
class MemorizationHeatmapScreen extends ConsumerWidget {
  const MemorizationHeatmapScreen({super.key});

  static const routeName = 'MemorizeHeatmap';
  static const routePath = '/memorize/heatmap';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final passage = ref.watch(memorizationPassageProvider);
    final progress = ref.watch(memorizationProgressProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Memory heatmap'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/memorize'),
        ),
      ),
      body: passage.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (p) {
          final prog = progress.value;
          return ReadableContentWidth(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.title, style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(
                  'Darker = higher mastery. Tap a cell for details.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 1.2,
                    ),
                    itemCount: p.chunks.length,
                    itemBuilder: (context, index) {
                      final chunk = p.chunks[index];
                      final level =
                          prog?.chunkProgress[chunk.id]?.masteryLevel ?? 0;
                      return Tooltip(
                        message: '${chunk.verseReference}\nMastery $level/5',
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: _heatColor(theme, level),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: theme.colorScheme.outlineVariant,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              chunk.verseReference
                                  .replaceAll('Matthew ', 'Mt '),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.labelSmall,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Color _heatColor(ThemeData theme, int mastery) {
    final t = mastery.clamp(0, 5) / 5;
    return Color.lerp(
      theme.colorScheme.surfaceContainerHighest,
      theme.colorScheme.primary,
      t,
    )!;
  }
}
