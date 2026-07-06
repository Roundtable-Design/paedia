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
import 'package:paedia/features/memorization/presentation/widgets/passage_stretch_drill.dart';

/// Quizlet-style marathon session for memorizing a full passage range.
class DeepWorkSessionScreen extends ConsumerStatefulWidget {
  const DeepWorkSessionScreen({super.key});

  static const routeName = 'MemorizeDeepWork';
  static const routePath = '/memorize/deep-work';

  @override
  ConsumerState<DeepWorkSessionScreen> createState() =>
      _DeepWorkSessionScreenState();
}

enum _DeepWorkStepKind { chunk, stretch }

class _DeepWorkStep {
  const _DeepWorkStep.chunk(this.chunkId) : stretchChunkIds = const [];
  const _DeepWorkStep.stretch(this.stretchChunkIds) : chunkId = null;

  final String? chunkId;
  final List<String> stretchChunkIds;

  _DeepWorkStepKind get kind =>
      chunkId != null ? _DeepWorkStepKind.chunk : _DeepWorkStepKind.stretch;
}

class _DeepWorkSessionScreenState extends ConsumerState<DeepWorkSessionScreen> {
  DeepWorkSession? _session;
  final _queue = <_DeepWorkStep>[];
  final _learning = <String>[];
  final _done = <String>[];
  final _doneInOrder = <String>[];
  var _queueIndex = 0;
  var _complete = false;
  static const _stretchEvery = 3;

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
    final session = composeDeepWorkSession(
      passage: passage,
      verseStart: verses.contains(start) ? start : verses.first,
      verseEnd: verses.last,
    );

    setState(() {
      _session = session;
      _queue.addAll(
        session.chunks.map((c) => _DeepWorkStep.chunk(c.chunkId)),
      );
    });
  }

  _DeepWorkStep? get _currentStep =>
      _queueIndex < _queue.length ? _queue[_queueIndex] : null;

  void _insertStretchIfNeeded() {
    if (_doneInOrder.isEmpty || _doneInOrder.length % _stretchEvery != 0) {
      return;
    }
    final stretchIds = _doneInOrder.length >= _stretchEvery
        ? _doneInOrder.sublist(_doneInOrder.length - _stretchEvery)
        : List<String>.from(_doneInOrder);
    _queue.insert(_queueIndex + 1, _DeepWorkStep.stretch(stretchIds));
  }

  void _advanceQueue() {
    if (_queueIndex + 1 >= _queue.length) {
      if (_learning.isEmpty) {
        setState(() => _complete = true);
      } else {
        final retryId = _learning.removeAt(0);
        setState(() {
          _queue.add(_DeepWorkStep.chunk(retryId));
        });
        _advanceQueue();
      }
      return;
    }
    setState(() => _queueIndex++);
  }

  void _onChunkPassed(String chunkId) {
    setState(() {
      _done.add(chunkId);
      _doneInOrder.add(chunkId);
      _learning.remove(chunkId);
    });
    _insertStretchIfNeeded();
    _advanceQueue();
  }

  void _onChunkNeedsReview(String chunkId) {
    setState(() {
      if (!_learning.contains(chunkId)) {
        _learning.add(chunkId);
      }
    });
    _advanceQueue();
  }

  void _onStretchComplete() {
    _advanceQueue();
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

          final step = _currentStep;
          if (step == null) {
            return const Center(child: Text('No chunks in range'));
          }

          final progress = progressAsync.value;
          final prefs =
              progress?.preferences ?? const MemorizationPreferences();
          final uid = currentUserUid;

          Widget body;
          if (step.kind == _DeepWorkStepKind.stretch) {
            final chunks = step.stretchChunkIds
                .map(passage.chunkById)
                .whereType<MemorizationChunk>()
                .toList();
            body = SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: PassageStretchDrill(
                key: ValueKey(step.stretchChunkIds.join('-')),
                chunks: chunks,
                gradingMode: progress?.gradingMode ?? GradingMode.hybrid,
                gradingService: ref.read(recitationGradingServiceProvider),
                onComplete: _onStretchComplete,
                onSkip: _onStretchComplete,
              ),
            );
          } else {
            final chunk = passage.chunkById(step.chunkId!);
            if (chunk == null) {
              body = Center(child: Text('Chunk ${step.chunkId} not found'));
            } else {
              final mastery =
                  progress?.chunkProgress[chunk.id]?.masteryLevel ?? 0;
              body = ChunkSessionFlow(
                key: ValueKey(chunk.id),
                chunk: chunk,
                isReview: true,
                masteryLevel: mastery,
                gradingMode: progress?.gradingMode ?? GradingMode.hybrid,
                uid: uid,
                chunkIndex: _done.length,
                chunkCount: session.totalCount,
                enabledDrills: prefs.enabledDrills,
                onChunkComplete: () => _onChunkPassed(chunk.id),
                onChunkRetry: () => _onChunkNeedsReview(chunk.id),
                deepWorkMode: true,
                passThreshold: prefs.deepWorkPassThreshold,
              );
            }
          }

          return Column(
            children: [
              _MarathonProgressBar(
                total: session.totalCount,
                done: _done.length,
                learning: _learning.length,
                isStretch: step.kind == _DeepWorkStepKind.stretch,
              ),
              Expanded(child: body),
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
    required this.isStretch,
  });

  final int total;
  final int done;
  final int learning;
  final bool isStretch;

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
            isStretch
                ? 'Put it together — recite a larger section'
                : '$done of $total chunks complete · $learning need review',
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
