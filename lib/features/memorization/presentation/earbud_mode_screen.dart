import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/domain/scripture_ref.dart';
import 'package:paedia/features/memorization/presentation/memorization_providers.dart';
import 'package:paedia/features/memorization/presentation/widgets/scripture_text.dart';
import 'package:paedia/features/memorization/presentation/widgets/verse_picker.dart';
import 'package:paedia/shared/layout/readable_content_width.dart';

/// Hands-free listen mode for memorization on the go.
class EarbudModeScreen extends ConsumerStatefulWidget {
  const EarbudModeScreen({super.key});

  static const routeName = 'MemorizeEarbud';
  static const routePath = '/memorize/earbud';

  @override
  ConsumerState<EarbudModeScreen> createState() => _EarbudModeScreenState();
}

class _EarbudModeScreenState extends ConsumerState<EarbudModeScreen> {
  var _index = 0;
  var _playing = false;
  var _autoPlay = true;

  List<MemorizationChunk> _chunks(
    MemorizationPassage passage,
    String? startVerse,
  ) {
    if (startVerse == null) return passage.chunks;
    return passage.chunks
        .where((c) => isVerseAtOrAfter(c.verseReference, startVerse))
        .toList();
  }

  Future<void> _playChunk(MemorizationChunk chunk) async {
    setState(() => _playing = true);
    try {
      await ref.read(memorizationTtsProvider).speak(
            chunk.audioText,
            cacheKey: chunk.id,
          );
    } catch (_) {}
    if (!mounted) return;
    setState(() => _playing = false);
  }

  Future<void> _playCurrent(List<MemorizationChunk> chunks) async {
    if (chunks.isEmpty) return;
    final chunk = chunks[_index.clamp(0, chunks.length - 1)];
    await _playChunk(chunk);
  }

  void _next(int max) {
    setState(() => _index = (_index + 1).clamp(0, max - 1));
    if (_autoPlay) {
      final passage = ref.read(memorizationPassageProvider).value;
      final progress = ref.read(memorizationProgressProvider).value;
      if (passage != null) {
        final chunks = _chunks(passage, progress?.currentVerseReference);
        _playCurrent(chunks);
      }
    }
  }

  void _prev() {
    setState(() => _index = (_index - 1).clamp(0, 999));
    if (_autoPlay) {
      final passage = ref.read(memorizationPassageProvider).value;
      final progress = ref.read(memorizationProgressProvider).value;
      if (passage != null) {
        final chunks = _chunks(passage, progress?.currentVerseReference);
        _playCurrent(chunks);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final passage = ref.watch(memorizationPassageProvider);
    final progress = ref.watch(memorizationProgressProvider).value;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text('Earbud mode'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.go('/memorize'),
        ),
        actions: [
          passage.maybeWhen(
            data: (p) => VersePickerAction(
              passage: p,
              currentVerse: progress?.currentVerseReference ??
                  p.chunks.first.verseReference,
              onVerseSelected: (verse) async {
                final uid = progress?.uid;
                if (uid != null && uid.isNotEmpty) {
                  await ref
                      .read(memorizationRepositoryProvider)
                      .setStartVerse(uid: uid, verseReference: verse);
                }
                final chunks = _chunks(p, verse);
                final idx = chunks.indexWhere((c) => c.verseReference == verse);
                setState(() => _index = idx >= 0 ? idx : 0);
                if (_autoPlay && chunks.isNotEmpty) {
                  await _playCurrent(chunks);
                }
              },
            ),
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
      body: passage.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (p) {
          final chunks = _chunks(p, progress?.currentVerseReference);
          if (chunks.isEmpty) {
            return const Center(child: Text('No chunks from this verse'));
          }
          final chunk = chunks[_index.clamp(0, chunks.length - 1)];

          return ReadableContentWidth(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  chunk.verseReference,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 24),
                ScriptureText(chunk.text, textAlign: TextAlign.center),
                const SizedBox(height: 32),
                Text(
                  '${_index + 1} / ${chunks.length}',
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  title: const Text('Auto-play on skip'),
                  value: _autoPlay,
                  onChanged: (v) => setState(() => _autoPlay = v),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton.filledTonal(
                      iconSize: 36,
                      onPressed: _index > 0 ? _prev : null,
                      icon: const Icon(Icons.skip_previous),
                    ),
                    const SizedBox(width: 16),
                    IconButton.filled(
                      iconSize: 48,
                      onPressed: _playing ? null : () => _playCurrent(chunks),
                      icon: Icon(_playing ? Icons.volume_up : Icons.play_arrow),
                    ),
                    const SizedBox(width: 16),
                    IconButton.filledTonal(
                      iconSize: 36,
                      onPressed: _index < chunks.length - 1
                          ? () => _next(chunks.length)
                          : null,
                      icon: const Icon(Icons.skip_next),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
