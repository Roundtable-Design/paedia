import 'package:flutter/material.dart';

import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/domain/recitation_grade.dart';
import 'package:paedia/features/memorization/domain/text_similarity.dart';
import 'package:paedia/features/memorization/presentation/widgets/scripture_text.dart';
import 'package:paedia/features/memorization/services/recitation_grading_service.dart';

/// First-letter typer drill with hybrid grading.
class FirstLetterDrill extends StatefulWidget {
  const FirstLetterDrill({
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
  State<FirstLetterDrill> createState() => _FirstLetterDrillState();
}

class _FirstLetterDrillState extends State<FirstLetterDrill> {
  final _controller = TextEditingController();
  RecitationGradeResult? _result;
  var _grading = false;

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
    });
    widget.onGraded?.call(result);
  }

  Color? _verdictColor(BuildContext context) {
    return switch (_result?.verdict) {
      LocalRecitationVerdict.correct => Colors.green.shade700,
      LocalRecitationVerdict.close => Colors.orange.shade800,
      LocalRecitationVerdict.incorrect => Theme.of(context).colorScheme.error,
      null => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final prompt = firstLetterPrompt(widget.chunk.text);

    return ScriptureDrillCard(
      verseReference: widget.chunk.verseReference,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Type from the prompt:', style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          ScriptureText(
            prompt,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Type the verse…',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => _submit(),
          ),
          if (_result != null) ...[
            const SizedBox(height: 12),
            Text(
              _result!.feedback,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: _verdictColor(context),
              ),
            ),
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
                : (_result?.verdict == LocalRecitationVerdict.correct
                    ? widget.onComplete
                    : _submit),
            child: Text(
              _result?.verdict == LocalRecitationVerdict.correct
                  ? 'Continue'
                  : 'Check',
            ),
          ),
        ],
      ),
    );
  }
}
