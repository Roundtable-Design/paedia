import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/domain/recitation_grade.dart';
import 'package:paedia/features/memorization/domain/text_similarity.dart';
import 'package:paedia/features/memorization/presentation/memorization_providers.dart';
import 'package:paedia/features/memorization/presentation/widgets/scripture_text.dart';
import 'package:paedia/features/memorization/services/recitation_grading_service.dart';
import 'package:paedia/features/memorization/services/speech_recognition_service.dart';

/// Voice recitation drill: speak the verse, AI grades with specific tips.
class VoiceReciteDrill extends ConsumerStatefulWidget {
  const VoiceReciteDrill({
    super.key,
    required this.chunk,
    required this.gradingService,
    required this.onComplete,
    this.onGraded,
    this.speechService,
  });

  final MemorizationChunk chunk;
  final RecitationGradingService gradingService;
  final VoidCallback onComplete;
  final void Function(RecitationGradeResult result)? onGraded;
  final SpeechRecognitionService? speechService;

  @override
  ConsumerState<VoiceReciteDrill> createState() => _VoiceReciteDrillState();
}

class _VoiceReciteDrillState extends ConsumerState<VoiceReciteDrill> {
  var _listening = false;
  var _grading = false;
  RecitationGradeResult? _result;
  String? _transcript;

  Future<void> _recordAndGrade() async {
    final SpeechRecognitionService speech =
        widget.speechService ?? ref.read(speechRecognitionServiceProvider);

    setState(() {
      _listening = true;
      _result = null;
      _transcript = null;
    });

    final transcript = await speech.listenOnce();
    if (!mounted) return;

    setState(() => _listening = false);

    if (transcript == null || transcript.isEmpty) {
      setState(() => _transcript = 'No speech detected — try again.');
      return;
    }

    setState(() {
      _grading = true;
      _transcript = transcript;
    });

    final result = await widget.gradingService.gradeVoice(
      expected: widget.chunk.text,
      transcript: transcript,
    );

    if (!mounted) return;
    setState(() {
      _grading = false;
      _result = result;
    });
    widget.onGraded?.call(result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ScriptureDrillCard(
      verseReference: widget.chunk.verseReference,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Recite aloud',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Tap the mic, speak the verse from memory, then get AI feedback.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          Center(
            child: FilledButton.tonalIcon(
              onPressed: (_listening || _grading) ? null : _recordAndGrade,
              icon: Icon(_listening ? Icons.mic : Icons.mic_none),
              label: Text(
                _listening
                    ? 'Listening…'
                    : _grading
                        ? 'Grading…'
                        : 'Tap to recite',
              ),
            ),
          ),
          if (_transcript != null) ...[
            const SizedBox(height: 16),
            Text('Heard:', style: theme.textTheme.labelLarge),
            Text(_transcript!, style: theme.textTheme.bodyMedium),
          ],
          if (_result != null) ...[
            const SizedBox(height: 12),
            Text(
              _result!.feedback,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: _result!.verdict == LocalRecitationVerdict.correct
                    ? Colors.green.shade700
                    : null,
              ),
            ),
            if (_result!.improvementTips.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Work on:', style: theme.textTheme.labelLarge),
              for (final tip in _result!.improvementTips)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('• '),
                      Expanded(child: Text(tip)),
                    ],
                  ),
                ),
            ],
          ],
        ],
      ),
      footer: Row(
        children: [
          if (_grading)
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          const Spacer(),
          FilledButton(
            onPressed: _result?.verdict == LocalRecitationVerdict.correct ||
                    _result?.verdict == LocalRecitationVerdict.close
                ? widget.onComplete
                : null,
            child: const Text('Continue'),
          ),
        ],
      ),
    );
  }
}
