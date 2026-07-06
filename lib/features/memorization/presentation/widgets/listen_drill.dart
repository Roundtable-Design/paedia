import 'package:flutter/material.dart';

import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/presentation/widgets/scripture_text.dart';
import 'package:paedia/features/memorization/services/memorization_tts.dart';

/// Listen drill: plays chunk audio via TTS.
class ListenDrill extends StatefulWidget {
  const ListenDrill({
    super.key,
    required this.chunk,
    required this.tts,
    required this.onComplete,
  });

  final MemorizationChunk chunk;
  final MemorizationTts tts;
  final VoidCallback onComplete;

  @override
  State<ListenDrill> createState() => _ListenDrillState();
}

class _ListenDrillState extends State<ListenDrill> {
  var _hasListened = false;
  var _speaking = false;
  var _playGeneration = 0;

  Future<void> _play() async {
    final generation = ++_playGeneration;
    setState(() => _speaking = true);
    try {
      await widget.tts.speak(
        widget.chunk.audioText,
        cacheKey: widget.chunk.id,
      );
    } catch (_) {
      // Allow continuing even if TTS fails (e.g. browser blocked).
    }
    if (!mounted || generation != _playGeneration) return;
    setState(() {
      _speaking = false;
      _hasListened = true;
    });
  }

  @override
  void dispose() {
    _playGeneration++;
    widget.tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScriptureDrillCard(
      verseReference: widget.chunk.verseReference,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScriptureText(widget.chunk.text),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _speaking ? null : _play,
            icon: Icon(_speaking ? Icons.volume_up : Icons.play_arrow),
            label: Text(_speaking ? 'Playing…' : 'Listen'),
          ),
        ],
      ),
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton(
            onPressed: widget.onComplete,
            child: Text(_hasListened ? 'Continue' : 'Continue without listening'),
          ),
        ],
      ),
    );
  }
}
