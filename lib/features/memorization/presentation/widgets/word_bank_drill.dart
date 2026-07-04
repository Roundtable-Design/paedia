import 'dart:math';

import 'package:flutter/material.dart';

import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/presentation/widgets/scripture_text.dart';

/// Word bank drill: tap words in order to reconstruct the chunk.
class WordBankDrill extends StatefulWidget {
  const WordBankDrill({
    super.key,
    required this.chunk,
    required this.onComplete,
  });

  final MemorizationChunk chunk;
  final VoidCallback onComplete;

  @override
  State<WordBankDrill> createState() => _WordBankDrillState();
}

class _WordBankDrillState extends State<WordBankDrill> {
  late final List<String> _targetWords;
  late final List<String> _bank;
  final _selected = <String>[];
  String? _feedback;

  @override
  void initState() {
    super.initState();
    _targetWords = widget.chunk.text
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    _bank = List<String>.from(_targetWords)..shuffle(Random(42));
  }

  void _tapWord(String word) {
    final nextIndex = _selected.length;
    if (nextIndex >= _targetWords.length) return;
    if (word != _targetWords[nextIndex]) {
      setState(() => _feedback = 'Not quite — try the next word.');
      return;
    }
    setState(() {
      _selected.add(word);
      _bank.remove(word);
      _feedback = null;
    });
  }

  void _reset() {
    setState(() {
      _selected.clear();
      _bank
        ..clear()
        ..addAll(_targetWords)
        ..shuffle(Random(42));
      _feedback = null;
    });
  }

  bool get _complete => _selected.length == _targetWords.length;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ScriptureDrillCard(
      verseReference: widget.chunk.verseReference,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScriptureText(
            _selected.isEmpty ? 'Tap words in order…' : _selected.join(' '),
            style: theme.textTheme.bodyLarge?.copyWith(
              color: _selected.isEmpty ? theme.colorScheme.outline : null,
            ),
          ),
          if (_feedback != null) ...[
            const SizedBox(height: 8),
            Text(
              _feedback!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final word in _bank)
                ActionChip(
                  label: Text(word),
                  onPressed: () => _tapWord(word),
                ),
            ],
          ),
        ],
      ),
      footer: Row(
        children: [
          TextButton(onPressed: _reset, child: const Text('Reset')),
          const Spacer(),
          if (_complete)
            FilledButton(
              onPressed: widget.onComplete,
              child: const Text('Done'),
            ),
        ],
      ),
    );
  }
}
