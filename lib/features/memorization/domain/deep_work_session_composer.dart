import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/domain/scripture_ref.dart';

/// A chunk in a deep-work marathon session.
class DeepWorkChunk {
  const DeepWorkChunk({
    required this.chunkId,
    required this.verseReference,
  });

  final String chunkId;
  final String verseReference;
}

/// Full deep-work queue for a verse range within a passage.
class DeepWorkSession {
  const DeepWorkSession({
    required this.chunks,
    required this.verseStart,
    required this.verseEnd,
  });

  final List<DeepWorkChunk> chunks;
  final String verseStart;
  final String verseEnd;

  int get totalCount => chunks.length;
}

/// Builds the full chunk list for a deep-work session over [verseStart]–[verseEnd].
DeepWorkSession composeDeepWorkSession({
  required MemorizationPassage passage,
  required String verseStart,
  required String verseEnd,
}) {
  final chunks = passage.chunks
      .where(
        (c) =>
            isVerseAtOrAfter(c.verseReference, verseStart) &&
            isVerseAtOrBefore(c.verseReference, verseEnd),
      )
      .map(
        (c) => DeepWorkChunk(
          chunkId: c.id,
          verseReference: c.verseReference,
        ),
      )
      .toList();

  return DeepWorkSession(
    chunks: chunks,
    verseStart: verseStart,
    verseEnd: verseEnd,
  );
}
