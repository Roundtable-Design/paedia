import 'package:flutter/material.dart';

import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/presentation/widgets/scripture_text.dart';

/// Tap-to-reveal drill: reveals the chunk word-by-word; user taps Done to finish.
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
  late final List<String> _words;
  var _revealedCount = 0;

  @override
  void initState() {
    super.initState();
    _words = widget.chunk.text
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
  }

  bool get _fullyRevealed => _revealedCount >= _words.length;

  void _revealNext() {
    if (_fullyRevealed) return;
    setState(() => _revealedCount++);
  }

  void _reset() {
    setState(() => _revealedCount = 0);
  }

  String get _displayText {
    if (_revealedCount == 0) return '• • • • •';
    final revealed = _words.take(_revealedCount).join(' ');
    if (_fullyRevealed) return revealed;
    return '$revealed …';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ScriptureDrillCard(
      verseReference: widget.chunk.verseReference,
      child: Semantics(
        label: 'Scripture chunk, tap to reveal next word',
        button: true,
        child: GestureDetector(
          onTap: _revealNext,
          child: ScriptureText(
            _displayText,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: _revealedCount == 0 ? theme.colorScheme.outline : null,
            ),
          ),
        ),
      ),
      footer: Row(
        children: [
          TextButton(onPressed: _reset, child: const Text('Reset')),
          const Spacer(),
          if (_fullyRevealed)
            FilledButton(
              onPressed: widget.onComplete,
              child: const Text('Done'),
            ),
        ],
      ),
    );
  }
}
