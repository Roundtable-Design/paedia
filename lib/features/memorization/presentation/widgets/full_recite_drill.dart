import 'package:flutter/material.dart';

import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/domain/recitation_grade.dart';
import 'package:paedia/features/memorization/domain/text_similarity.dart';
import 'package:paedia/features/memorization/presentation/widgets/scripture_text.dart';
import 'package:paedia/features/memorization/services/recitation_grading_service.dart';

/// Full recite drill: type from memory with grading.
class FullReciteDrill extends StatefulWidget {
  const FullReciteDrill({
    super.key,
    required this.chunk,
    required this.gradingMode,
    required this.gradingService,
    required this.onComplete,
    this.onGraded,
  });

  final MemorizationChunk chunk;
  final GradingMode gradingMode;
  final RecitationGradingService gradingService;
  final VoidCallback onComplete;
  final void Function(RecitationGradeResult result)? onGraded;

  @override
  State<FullReciteDrill> createState() => _FullReciteDrillState();
}

class _FullReciteDrillState extends State<FullReciteDrill> {
  final _controller = TextEditingController();
  RecitationGradeResult? _result;
  var _grading = false;
  var _revealed = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _grading = true);
    final result = await widget.gradingService.grade(
      expected: widget.chunk.text,
      attempt: _controller.text,
      mode: widget.gradingMode,
    );
    if (!mounted) return;
    setState(() {
      _grading = false;
      _result = result;
      if (result.verdict != LocalRecitationVerdict.correct) {
        _revealed = true;
      }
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
            'Recite from memory',
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'Type the verse from memory…',
              border: OutlineInputBorder(),
            ),
          ),
          if (_revealed) ...[
            const SizedBox(height: 12),
            ScriptureText(widget.chunk.text),
          ],
          if (_result != null) ...[
            const SizedBox(height: 8),
            Text(_result!.feedback, style: theme.textTheme.bodyMedium),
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
            onPressed: _grading
                ? null
                : (_result?.verdict == LocalRecitationVerdict.correct ||
                        _result?.verdict == LocalRecitationVerdict.close
                    ? widget.onComplete
                    : _submit),
            child: Text(
              _result == null
                  ? 'Check'
                  : (_result!.verdict == LocalRecitationVerdict.incorrect
                      ? 'Try again'
                      : 'Continue'),
            ),
          ),
        ],
      ),
    );
  }
}
