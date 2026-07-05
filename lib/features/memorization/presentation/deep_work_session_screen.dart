import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '/auth/firebase_auth/auth_util.dart';
import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/data/memorization_preferences.dart';
import 'package:paedia/features/memorization/domain/deep_work_session_composer.dart';
import 'package:paedia/features/memorization/domain/recitation_grade.dart';
import 'package:paedia/features/memorization/domain/scripture_ref.dart';
import 'package:paedia/features/memorization/presentation/memorization_providers.dart';
import 'package:paedia/features/memorization/presentation/widgets/chunk_session_flow.dart';

/// Quizlet-style marathon session for memorizing a full passage range.
class DeepWorkSessionScreen extends ConsumerStatefulWidget {
  const DeepWorkSessionScreen({super.key});

  static const routeName = 'MemorizeDeepWork';
  static const routePath = '/memorize/deep-work';

  @override
  ConsumerState<DeepWorkSessionScreen> createState() =>
      _DeepWorkSessionScreenState();
}

class _DeepWorkSessionScreenState extends ConsumerState<DeepWorkSessionScreen> {
  DeepWorkSession? _session;
  final _pending = <String>[];
  final _learning = <String>[];
  final _done = <String>{};
  String? _activeChunkId;
  var _complete = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initSession());
  }

  void _initSession() {
    final passage = ref.read(memorizationPassageProvider).value;
    final progress = ref.read(memorizationProgressProvider).value;
    if (passage == null || progress == null) return;

    final verses = orderedVerseReferencesFromChunks(passage.chunks);
    if (verses.isEmpty) return;

    final start = progress.currentVerseReference;
    final end = verses.last;

    final session = composeDeepWorkSession(
      passage: passage,
      verseStart: verses.contains(start) ? start : verses.first,
      verseEnd: end,
    );

    setState(() {
      _session = session;
      _pending.addAll(session.chunks.map((c) => c.chunkId));
      _activeChunkId = _pending.isNotEmpty ? _pending.removeAt(0) : null;
    });
  }

  void _onChunkPassed() {
    final id = _activeChunkId;
    if (id == null) return;
    setState(() {
      _done.add(id);
      _learning.remove(id);
      if (_pending.isNotEmpty) {
        _activeChunkId = _pending.removeAt(0);
      } else if (_learning.isNotEmpty) {
        _activeChunkId = _learning.removeAt(0);
      } else {
        _activeChunkId = null;
        _complete = true;
      }
    });
  }

  void _onChunkNeedsReview() {
    final id = _activeChunkId;
    if (id == null) return;
    setState(() {
      if (!_learning.contains(id)) {
        _learning.add(id);
      }
      if (_pending.isNotEmpty) {
        _activeChunkId = _pending.removeAt(0);
      } else if (_learning.isNotEmpty) {
        _activeChunkId = _learning.removeAt(0);
      } else {
        _activeChunkId = id;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final passageAsync = ref.watch(memorizationPassageProvider);
    final progressAsync = ref.watch(memorizationProgressProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Deep work'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.go('/memorize'),
        ),
      ),
      body: passageAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (passage) {
          final session = _session;
          if (session == null) {
            return const Center(child: CircularProgressIndicator());
          }

          if (_complete) {
            return _DeepWorkComplete(
              doneCount: _done.length,
              onDone: () => context.go('/memorize'),
            );
          }

          final activeId = _activeChunkId;
          if (activeId == null) {
            return const Center(child: Text('No chunks in range'));
          }

          final chunk = passage.chunkById(activeId);
          if (chunk == null) {
            return Center(child: Text('Chunk $activeId not found'));
          }

          final progress = progressAsync.value;
          final mastery =
              progress?.chunkProgress[chunk.id]?.masteryLevel ?? 0;
          final uid = currentUserUid;
          final prefs = progress?.preferences ?? const MemorizationPreferences();

          return Column(
            children: [
              _MarathonProgressBar(
                total: session.totalCount,
                done: _done.length,
                learning: _learning.length,
              ),
              Expanded(
                child: ChunkSessionFlow(
                  key: ValueKey(activeId),
                  chunk: chunk,
                  isReview: true,
                  masteryLevel: mastery,
                  gradingMode: progress?.gradingMode ?? GradingMode.hybrid,
                  uid: uid,
                  chunkIndex: _done.length,
                  chunkCount: session.totalCount,
                  enabledDrills: prefs.enabledDrills,
                  onChunkComplete: _onChunkPassed,
                  onChunkRetry: _onChunkNeedsReview,
                  deepWorkMode: true,
                  passThreshold: prefs.deepWorkPassThreshold,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MarathonProgressBar extends StatelessWidget {
  const _MarathonProgressBar({
    required this.total,
    required this.done,
    required this.learning,
  });

  final int total;
  final int done;
  final int learning;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      color: theme.colorScheme.surfaceContainerHighest,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$done of $total chunks complete · $learning need review',
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: total == 0 ? 0 : done / total),
        ],
      ),
    );
  }
}

class _DeepWorkComplete extends StatelessWidget {
  const _DeepWorkComplete({required this.doneCount, required this.onDone});

  final int doneCount;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.emoji_events_outlined,
              size: 64, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 16),
          Text('Deep work complete!',
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text('You worked through $doneCount chunks.'),
          const SizedBox(height: 24),
          FilledButton(onPressed: onDone, child: const Text('Back to home')),
        ],
      ),
    );
  }
}
