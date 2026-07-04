import 'dart:math';

import 'package:flutter/material.dart';

import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/presentation/widgets/scripture_text.dart';

/// Reorder drill: tap phrases in the correct order.
class ReorderDrill extends StatefulWidget {
  const ReorderDrill({
    super.key,
    required this.chunk,
    required this.onComplete,
  });

  final MemorizationChunk chunk;
  final VoidCallback onComplete;

  @override
  State<ReorderDrill> createState() => _ReorderDrillState();
}

class _ReorderDrillState extends State<ReorderDrill> {
  late final List<String> _phrases;
  late final List<String> _bank;
  final _ordered = <String>[];

  @override
  void initState() {
    super.initState();
    final parts = widget.chunk.text.split(',');
    _phrases = parts.length > 1
        ? parts.map((p) => p.trim()).where((p) => p.isNotEmpty).toList()
        : [
            widget.chunk.text
                .split(RegExp(r'\s+'))
                .chunked(4)
                .map((w) => w.join(' '))
                .join(', '),
          ];
    if (_phrases.length == 1) {
      final words = widget.chunk.text.split(RegExp(r'\s+'));
      _phrases.replaceRange(
        0,
        1,
        words.chunked(3).map((g) => g.join(' ')).toList(),
      );
    }
    _bank = List<String>.from(_phrases)..shuffle(Random(7));
  }

  void _tap(String phrase) {
    final expected = _phrases[_ordered.length];
    if (phrase != expected) return;
    setState(() {
      _ordered.add(phrase);
      _bank.remove(phrase);
    });
  }

  void _reset() {
    setState(() {
      _ordered.clear();
      _bank
        ..clear()
        ..addAll(_phrases)
        ..shuffle(Random(7));
    });
  }

  bool get _complete => _ordered.length == _phrases.length;

  @override
  Widget build(BuildContext context) {
    return ScriptureDrillCard(
      verseReference: widget.chunk.verseReference,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_ordered.isNotEmpty) ScriptureText(_ordered.join(', ')),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final phrase in _bank)
                ActionChip(
                  label: Text(phrase),
                  onPressed: () => _tap(phrase),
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

extension _ChunkedList on List<String> {
  List<List<String>> chunked(int size) {
    final result = <List<String>>[];
    for (var i = 0; i < length; i += size) {
      result.add(sublist(i, i + size > length ? length : i + size));
    }
    return result;
  }
}
