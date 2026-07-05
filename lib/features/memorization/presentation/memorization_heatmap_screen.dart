import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:paedia/features/memorization/data/known_scripture.dart';
import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/presentation/memorization_providers.dart';
import 'package:paedia/shared/layout/readable_content_width.dart';

/// Visual heatmap of chunk mastery across the passage.
class MemorizationHeatmapScreen extends ConsumerStatefulWidget {
  const MemorizationHeatmapScreen({super.key});

  static const routeName = 'MemorizeHeatmap';
  static const routePath = '/memorize/heatmap';

  @override
  ConsumerState<MemorizationHeatmapScreen> createState() =>
      _MemorizationHeatmapScreenState();
}

class _MemorizationHeatmapScreenState
    extends ConsumerState<MemorizationHeatmapScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Active passage'),
            Tab(text: 'Known scriptures'),
          ],
        ),
      ),
      body: passage.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (p) {
          final prog = progress.value;
          return TabBarView(
            controller: _tabController,
            children: [
              _PassageHeatmap(passage: p, progress: prog, theme: theme),
              _KnownHeatmap(progress: prog, theme: theme),
            ],
          );
        },
      ),
    );
  }
}

class _PassageHeatmap extends StatelessWidget {
  const _PassageHeatmap({
    required this.passage,
    required this.progress,
    required this.theme,
  });

  final MemorizationPassage passage;
  final UserMemorizationProgress? progress;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return ReadableContentWidth(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(passage.title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            'Darker = higher mastery. Tap a cell for details.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.2,
              ),
              itemCount: passage.chunks.length,
              itemBuilder: (context, index) {
                final chunk = passage.chunks[index];
                final level =
                    progress?.chunkProgress[chunk.id]?.masteryLevel ?? 0;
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
                        chunk.verseReference.replaceAll('Matthew ', 'Mt '),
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

class _KnownHeatmap extends StatelessWidget {
  const _KnownHeatmap({required this.progress, required this.theme});

  final UserMemorizationProgress? progress;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final known = progress?.knownScriptures ?? [];
    if (known.isEmpty) {
      return const Center(child: Text('No known scriptures yet.'));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: known.length,
      separatorBuilder: (_, __) => const Divider(),
      itemBuilder: (context, index) {
        final entry = known[index];
        final due = entry.srs.nextReviewDate != null &&
            !entry.srs.nextReviewDate!.isAfter(DateTime.now());
        return ListTile(
          title: Text(entry.reference),
          subtitle: Text(entry.text, maxLines: 2, overflow: TextOverflow.ellipsis),
          trailing: due ? const Chip(label: Text('Due')) : null,
        );
      },
    );
  }
}
