import 'srs_scheduler.dart';

/// Session length presets (approximate minutes).
enum SessionPreset { quick, standard, deep }

int maxReviewsForPreset(SessionPreset preset) {
  switch (preset) {
    case SessionPreset.quick:
      return 5;
    case SessionPreset.standard:
      return 15;
    case SessionPreset.deep:
      return 25;
  }
}

int estimatedMinutesForPreset(SessionPreset preset) {
  switch (preset) {
    case SessionPreset.quick:
      return 3;
    case SessionPreset.standard:
      return 8;
    case SessionPreset.deep:
      return 15;
  }
}

/// A chunk scheduled for today's session.
class SessionChunk {
  const SessionChunk({
    required this.chunkId,
    required this.isReview,
    required this.isNew,
  });

  final String chunkId;
  final bool isReview;
  final bool isNew;
}

/// Composed daily session queue.
class ComposedSession {
  const ComposedSession({
    required this.chunks,
    required this.includesCumulativeChain,
    required this.estimatedMinutes,
    required this.currentVerseReference,
  });

  final List<SessionChunk> chunks;
  final bool includesCumulativeChain;
  final int estimatedMinutes;
  final String currentVerseReference;
}

/// New chunks introduced per session from learning pace (1–2 verses/day).
int newChunksForPace(int learningPaceVersesPerDay, SessionPreset preset) {
  final pace = learningPaceVersesPerDay.clamp(1, 2);
  if (preset == SessionPreset.deep) return pace + 1;
  return pace;
}

/// Builds today's session: overdue SRS reviews, then new chunks, capped by preset.
ComposedSession composeSession({
  required SessionPreset preset,
  required List<String> dueReviewChunkIds,
  required List<String> newChunkIds,
  required String currentVerseReference,
  int learningPaceVersesPerDay = 1,
  DateTime? now,
}) {
  final maxReviews = maxReviewsForPreset(preset);
  final reviews = dueReviewChunkIds.take(maxReviews).toList();

  final newSlots = newChunksForPace(learningPaceVersesPerDay, preset);
  final newChunks = newChunkIds.take(newSlots).toList();

  final chunks = <SessionChunk>[
    for (final id in reviews)
      SessionChunk(chunkId: id, isReview: true, isNew: false),
    for (final id in newChunks)
      SessionChunk(chunkId: id, isReview: false, isNew: true),
  ];

  return ComposedSession(
    chunks: chunks,
    includesCumulativeChain: chunks.isNotEmpty,
    estimatedMinutes: estimatedMinutesForPreset(preset),
    currentVerseReference: currentVerseReference,
  );
}

/// Sorts chunk IDs by review urgency (overdue first).
List<String> sortDueReviews(
  Map<String, SrsState> srsByChunkId,
  DateTime now,
) {
  final due = srsByChunkId.entries
      .where((e) => isChunkDueForReview(e.value, now))
      .toList()
    ..sort((a, b) {
      final aDate =
          a.value.nextReviewDate ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDate =
          b.value.nextReviewDate ?? DateTime.fromMillisecondsSinceEpoch(0);
      return aDate.compareTo(bDate);
    });
  return due.map((e) => e.key).toList();
}
