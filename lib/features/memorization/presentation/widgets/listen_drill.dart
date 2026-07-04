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
  var _played = false;
  var _speaking = false;

  Future<void> _play() async {
    setState(() => _speaking = true);
    try {
      await widget.tts.speak(
        widget.chunk.audioText,
        cacheKey: widget.chunk.id,
      );
    } catch (_) {
      // Allow continuing even if TTS fails (e.g. browser blocked).
    }
    if (!mounted) return;
    setState(() {
      _speaking = false;
      _played = true;
    });
  }

  @override
  void dispose() {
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
            label: Text(_speaking ? 'Preparing…' : 'Listen'),
          ),
        ],
      ),
      footer: FilledButton(
        onPressed: _played ? widget.onComplete : null,
        child: const Text('Continue'),
      ),
    );
  }
}
