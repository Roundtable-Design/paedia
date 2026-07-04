import 'package:flutter/material.dart';

import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/presentation/widgets/scripture_text.dart';

/// Interactive cumulative chain: recite all learned chunks in order.
class CumulativeChainDrill extends StatefulWidget {
  const CumulativeChainDrill({
    super.key,
    required this.chunks,
    required this.throughReference,
    required this.onComplete,
  });

  final List<MemorizationChunk> chunks;
  final String throughReference;
  final VoidCallback onComplete;

  @override
  State<CumulativeChainDrill> createState() => _CumulativeChainDrillState();
}

class _CumulativeChainDrillState extends State<CumulativeChainDrill> {
  var _revealedIndex = -1;

  void _revealNext() {
    if (_revealedIndex + 1 >= widget.chunks.length) return;
    setState(() => _revealedIndex++);
  }

  bool get _allRevealed => _revealedIndex >= widget.chunks.length - 1;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ScriptureDrillCard(
      verseReference: 'Through ${widget.throughReference}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Cumulative chain',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Tap to reveal each chunk in order, then recite aloud.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < widget.chunks.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: i <= _revealedIndex
                  ? ScriptureText(widget.chunks[i].text)
                  : GestureDetector(
                      onTap: i == _revealedIndex + 1 ? _revealNext : null,
                      child: Text(
                        '• ${widget.chunks[i].verseReference}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.outline,
                        ),
                      ),
                    ),
            ),
        ],
      ),
      footer: FilledButton(
        onPressed: _allRevealed ? widget.onComplete : null,
        child: const Text('Done'),
      ),
    );
  }
}
