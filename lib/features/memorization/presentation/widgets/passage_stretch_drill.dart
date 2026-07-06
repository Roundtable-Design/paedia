import 'package:flutter/material.dart';

import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/domain/recitation_grade.dart';
import 'package:paedia/features/memorization/presentation/widgets/full_recite_drill.dart';
import 'package:paedia/features/memorization/presentation/widgets/scripture_text.dart';
import 'package:paedia/features/memorization/services/recitation_grading_service.dart';

/// Recite a larger stretch of the passage built from multiple chunks.
class PassageStretchDrill extends StatelessWidget {
  const PassageStretchDrill({
    super.key,
    required this.chunks,
    required this.gradingMode,
    required this.gradingService,
    required this.onComplete,
    this.onSkip,
  });

  final List<MemorizationChunk> chunks;
  final GradingMode gradingMode;
  final RecitationGradingService gradingService;
  final VoidCallback onComplete;
  final VoidCallback? onSkip;

  MemorizationChunk get _combinedChunk {
    final text = chunks.map((c) => c.text).join(' ');
    final first = chunks.first;
    final last = chunks.last;
    final ref = first.verseReference == last.verseReference
        ? first.verseReference
        : '${first.verseReference}–${last.verseReference.split(':').last}';
    return MemorizationChunk(
      id: 'stretch_${first.id}_${last.id}',
      passageId: first.passageId,
      chapter: first.chapter,
      sectionId: 'stretch',
      verseReference: ref,
      chunkIndexInVerse: 0,
      chunkIndexInPassage: first.chunkIndexInPassage,
      text: text,
      audioText: text,
      wordCount: text.split(RegExp(r'\s+')).length,
      tags: const ['stretch'],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ScriptureDrillCard(
          verseReference: _combinedChunk.verseReference,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Put it together',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Recite this larger section from memory so you keep the flow of '
                'the passage, not just isolated phrases.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              ScriptureText(_combinedChunk.text),
            ],
          ),
        ),
        const SizedBox(height: 12),
        FullReciteDrill(
          chunk: _combinedChunk,
          gradingMode: gradingMode,
          gradingService: gradingService,
          onComplete: onComplete,
        ),
        if (onSkip != null) ...[
          const SizedBox(height: 8),
          TextButton(onPressed: onSkip, child: const Text('Skip for now')),
        ],
      ],
    );
  }
}
