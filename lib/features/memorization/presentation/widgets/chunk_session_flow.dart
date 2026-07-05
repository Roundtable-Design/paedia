import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/domain/drill_sequence.dart';
import 'package:paedia/features/memorization/data/memorization_preferences.dart';
import 'package:paedia/features/memorization/domain/mastery_gating.dart';
import 'package:paedia/features/memorization/domain/recitation_grade.dart';
import 'package:paedia/features/memorization/domain/srs_scheduler.dart';
import 'package:paedia/features/memorization/presentation/memorization_providers.dart';
import 'package:paedia/features/memorization/presentation/widgets/cumulative_chain_drill.dart';
import 'package:paedia/features/memorization/presentation/widgets/first_letter_drill.dart';
import 'package:paedia/features/memorization/presentation/widgets/full_recite_drill.dart';
import 'package:paedia/features/memorization/presentation/widgets/listen_drill.dart';
import 'package:paedia/features/memorization/presentation/widgets/reorder_drill.dart';
import 'package:paedia/features/memorization/presentation/widgets/session_step_indicator.dart';
import 'package:paedia/features/memorization/presentation/widgets/srs_rating_widget.dart';
import 'package:paedia/features/memorization/presentation/widgets/tap_to_reveal_drill.dart';
import 'package:paedia/features/memorization/presentation/widgets/voice_recite_drill.dart';
import 'package:paedia/features/memorization/presentation/widgets/word_bank_drill.dart';
import 'package:paedia/features/memorization/services/memorization_tts.dart';
import 'package:paedia/features/memorization/services/recitation_grading_service.dart';
import 'package:paedia/shared/layout/readable_content_width.dart';

/// Runs the full drill pipeline for one session chunk.
class ChunkSessionFlow extends ConsumerStatefulWidget {
  const ChunkSessionFlow({
    super.key,
    required this.chunk,
    required this.isReview,
    required this.masteryLevel,
    required this.gradingMode,
    required this.uid,
    required this.chunkIndex,
    required this.chunkCount,
    required this.onChunkComplete,
    this.chainChunks = const [],
    this.throughReference,
    this.showCumulativeChain = false,
    this.tts,
    this.gradingService,
    this.enabledDrills,
    this.onChunkRetry,
    this.deepWorkMode = false,
    this.passThreshold = DeepWorkPassThreshold.standard,
  });

  final MemorizationChunk chunk;
  final bool isReview;
  final int masteryLevel;
  final GradingMode gradingMode;
  final String uid;
  final int chunkIndex;
  final int chunkCount;
  final VoidCallback onChunkComplete;
  final List<MemorizationChunk> chainChunks;
  final String? throughReference;
  final bool showCumulativeChain;
  final MemorizationTts? tts;
  final RecitationGradingService? gradingService;
  final Set<DrillType>? enabledDrills;
  final VoidCallback? onChunkRetry;
  final bool deepWorkMode;
  final DeepWorkPassThreshold passThreshold;

  @override
  ConsumerState<ChunkSessionFlow> createState() => _ChunkSessionFlowState();
}

class _ChunkSessionFlowState extends ConsumerState<ChunkSessionFlow> {
  late final List<DrillType> _steps;
  var _stepIndex = 0;
  var _showSrs = false;
  var _showChain = false;
  SrsRating? _suggestedRating;

  @override
  void initState() {
    super.initState();
    _steps = buildDrillSequence(
      masteryLevel: widget.masteryLevel,
      isReview: widget.isReview,
      enabledDrills: widget.enabledDrills,
    );
  }

  @override
  void didUpdateWidget(ChunkSessionFlow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.chunk.id != widget.chunk.id ||
        oldWidget.masteryLevel != widget.masteryLevel ||
        oldWidget.isReview != widget.isReview ||
        oldWidget.enabledDrills != widget.enabledDrills) {
      _steps = buildDrillSequence(
        masteryLevel: widget.masteryLevel,
        isReview: widget.isReview,
        enabledDrills: widget.enabledDrills,
      );
      _stepIndex = 0;
      _showSrs = false;
      _showChain = false;
      _suggestedRating = null;
    }
  }

  void _advanceDrill() {
    if (_stepIndex + 1 < _steps.length) {
      setState(() => _stepIndex++);
      return;
    }
    setState(() => _showSrs = true);
  }

  Future<void> _onSrsRated(SrsRating rating) async {
    if (widget.deepWorkMode &&
        rating == SrsRating.again &&
        widget.onChunkRetry != null) {
      widget.onChunkRetry!();
      return;
    }

    if (!widget.chunk.id.startsWith('known:')) {
      await ref.read(memorizationRepositoryProvider).recordSrsRating(
            uid: widget.uid,
            chunkId: widget.chunk.id,
            rating: rating,
          );
    } else {
      final knownId = widget.chunk.id.replaceFirst('known:', '');
      await ref.read(memorizationRepositoryProvider).recordKnownScriptureRating(
            uid: widget.uid,
            knownId: knownId,
            rating: rating,
          );
    }
    if (!mounted) return;
    if (widget.showCumulativeChain && widget.chainChunks.isNotEmpty) {
      setState(() {
        _showSrs = false;
        _showChain = true;
      });
      return;
    }
    widget.onChunkComplete();
  }

  void _onGraded(RecitationGradeResult result) {
    setState(() => _suggestedRating = result.suggestedSrsRating());
  }

  @override
  Widget build(BuildContext context) {
    final MemorizationTts tts =
        widget.tts ?? ref.watch(memorizationTtsProvider);
    final RecitationGradingService grading =
        widget.gradingService ?? ref.watch(recitationGradingServiceProvider);

    if (_showChain) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          CumulativeChainDrill(
            chunks: widget.chainChunks,
            throughReference:
                widget.throughReference ?? widget.chunk.verseReference,
            onComplete: widget.onChunkComplete,
          ),
        ],
      );
    }

    if (_showSrs) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SessionStepIndicator(
            steps: _steps,
            currentIndex: _steps.length - 1,
            chunkLabel:
                'Chunk ${widget.chunkIndex + 1} of ${widget.chunkCount}',
          ),
          const SizedBox(height: 16),
          SrsRatingWidget(
            suggested: _suggestedRating,
            onRated: _onSrsRated,
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ReadableContentWidth(
          child: SessionStepIndicator(
            steps: _steps,
            currentIndex: _stepIndex,
            chunkLabel:
                'Chunk ${widget.chunkIndex + 1} of ${widget.chunkCount}',
          ),
        ),
        const SizedBox(height: 16),
        _buildDrill(tts, grading),
      ],
    );
  }

  Widget _buildDrill(MemorizationTts tts, RecitationGradingService grading) {
    final drill = _steps[_stepIndex];
    switch (drill) {
      case DrillType.listen:
        return ListenDrill(
          chunk: widget.chunk,
          tts: tts,
          onComplete: _advanceDrill,
        );
      case DrillType.tapToReveal:
        return TapToRevealDrill(
          chunk: widget.chunk,
          onComplete: _advanceDrill,
        );
      case DrillType.wordBankEasy:
      case DrillType.wordBankHard:
        return WordBankDrill(
          chunk: widget.chunk,
          onComplete: _advanceDrill,
        );
      case DrillType.reorder:
        return ReorderDrill(
          chunk: widget.chunk,
          onComplete: _advanceDrill,
        );
      case DrillType.firstLetter:
        return FirstLetterDrill(
          chunk: widget.chunk,
          gradingMode: widget.gradingMode,
          gradingService: grading,
          onGraded: _onGraded,
          onComplete: _advanceDrill,
        );
      case DrillType.fullRecite:
        return FullReciteDrill(
          chunk: widget.chunk,
          gradingMode: widget.gradingMode,
          gradingService: grading,
          onGraded: _onGraded,
          onComplete: _advanceDrill,
        );
      case DrillType.voiceRecite:
        return VoiceReciteDrill(
          chunk: widget.chunk,
          gradingService: grading,
          onGraded: _onGraded,
          onComplete: _advanceDrill,
        );
      case DrillType.shadow:
      case DrillType.cumulativeChain:
        return TapToRevealDrill(
          chunk: widget.chunk,
          onComplete: _advanceDrill,
        );
    }
  }
}
