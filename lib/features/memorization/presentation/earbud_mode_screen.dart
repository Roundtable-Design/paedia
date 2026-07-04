import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:paedia/features/memorization/presentation/memorization_providers.dart';
import 'package:paedia/features/memorization/presentation/widgets/scripture_text.dart';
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

  Future<void> _playCurrent() async {
    final passage = ref.read(memorizationPassageProvider).value;
    if (passage == null || passage.chunks.isEmpty) return;
    final chunk = passage.chunks[_index.clamp(0, passage.chunks.length - 1)];
    setState(() => _playing = true);
    await ref.read(memorizationTtsProvider).speak(chunk.audioText);
    if (!mounted) return;
    setState(() => _playing = false);
  }

  void _next() {
    final passage = ref.read(memorizationPassageProvider).value;
    if (passage == null) return;
    setState(() {
      _index = (_index + 1).clamp(0, passage.chunks.length - 1);
    });
  }

  void _prev() {
    setState(() => _index = (_index - 1).clamp(0, 999));
  }

  @override
  Widget build(BuildContext context) {
    final passage = ref.watch(memorizationPassageProvider);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text('Earbud mode'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.go('/memorize'),
        ),
      ),
      body: passage.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (p) {
          if (p.chunks.isEmpty) {
            return const Center(child: Text('No chunks available'));
          }
          final chunk = p.chunks[_index.clamp(0, p.chunks.length - 1)];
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
                ScriptureText(
                  chunk.text,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                Text(
                  '${_index + 1} / ${p.chunks.length}',
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 24),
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
                      onPressed: _playing ? null : _playCurrent,
                      icon: Icon(_playing ? Icons.volume_up : Icons.play_arrow),
                    ),
                    const SizedBox(width: 16),
                    IconButton.filledTonal(
                      iconSize: 36,
                      onPressed: _index < p.chunks.length - 1 ? _next : null,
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
