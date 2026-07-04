import 'package:flutter/material.dart';

import 'package:paedia/features/memorization/data/memorization_models.dart';

/// Tap-to-reveal drill for a single chunk (FR-7.3.1).
class TapToRevealDrill extends StatefulWidget {
  const TapToRevealDrill({
    super.key,
    required this.chunk,
    required this.onComplete,
  });

  final MemorizationChunk chunk;
  final VoidCallback onComplete;

  @override
  State<TapToRevealDrill> createState() => _TapToRevealDrillState();
}

class _TapToRevealDrillState extends State<TapToRevealDrill> {
  var _revealedCount = 0;
  late final List<String> _phrases;

  @override
  void initState() {
    super.initState();
    _phrases = widget.chunk.text.split(',').map((s) => s.trim()).toList();
    if (_phrases.length == 1) {
      _phrases.replaceRange(
        0,
        1,
        widget.chunk.text.split(' ').chunked(4).map((w) => w.join(' ')),
      );
    }
  }

  void _revealNext() {
    if (_revealedCount >= _phrases.length) {
      widget.onComplete();
      return;
    }
    setState(() => _revealedCount++);
    if (_revealedCount >= _phrases.length) {
      widget.onComplete();
    }
  }

  void _reset() {
    setState(() => _revealedCount = 0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.chunk.verseReference,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Semantics(
              label: 'Scripture chunk, tap to reveal',
              child: GestureDetector(
                onTap: _revealNext,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < _phrases.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          i < _revealedCount ? _phrases[i] : '• • • • •',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: i < _revealedCount
                                ? null
                                : theme.colorScheme.outline,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                TextButton(onPressed: _reset, child: const Text('Reset')),
                const Spacer(),
                if (_revealedCount >= _phrases.length)
                  FilledButton(
                    onPressed: widget.onComplete,
                    child: const Text('Done'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

extension _ChunkedList on List<String> {
  List<List<String>> chunked(int size) {
    final result = <List<String>>[];
    for (var i = 0; i < length; i += size) {
      result.add(sublist(i, i + size > length ? length : i + size));
    }
    return result;
  }
}
