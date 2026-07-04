import 'package:paedia/features/memorization/data/memorization_models.dart';

/// Parsed scripture reference (e.g. Matthew 5:12).
class ScriptureRef {
  const ScriptureRef({
    required this.book,
    required this.chapter,
    required this.verse,
  });

  final String book;
  final int chapter;
  final int verse;

  /// Compares refs in canonical reading order (same book assumed).
  int compareTo(ScriptureRef other) {
    if (chapter != other.chapter) return chapter.compareTo(other.chapter);
    return verse.compareTo(other.verse);
  }

  String get display => '$book $chapter:$verse';

  @override
  bool operator ==(Object other) =>
      other is ScriptureRef &&
      book == other.book &&
      chapter == other.chapter &&
      verse == other.verse;

  @override
  int get hashCode => Object.hash(book, chapter, verse);
}

/// Parses "Matthew 5:12" style references.
ScriptureRef? parseVerseReference(String reference) {
  final trimmed = reference.trim();
  final match = RegExp(r'^(.+?)\s+(\d+):(\d+)$').firstMatch(trimmed);
  if (match == null) return null;
  return ScriptureRef(
    book: match.group(1)!.trim(),
    chapter: int.parse(match.group(2)!),
    verse: int.parse(match.group(3)!),
  );
}

bool isVerseAtOrAfter(String reference, String startReference) {
  final ref = parseVerseReference(reference);
  final start = parseVerseReference(startReference);
  if (ref == null || start == null) return true;
  if (ref.book.toLowerCase() != start.book.toLowerCase()) return true;
  return ref.compareTo(start) >= 0;
}

bool isVerseAtOrBefore(String reference, String throughReference) {
  final ref = parseVerseReference(reference);
  final through = parseVerseReference(throughReference);
  if (ref == null || through == null) return false;
  if (ref.book.toLowerCase() != through.book.toLowerCase()) return false;
  return ref.compareTo(through) <= 0;
}

/// Unique verse references in passage order.
List<String> orderedVerseReferencesFromChunks(List<MemorizationChunk> chunks) {
  final seen = <String>{};
  final ordered = <String>[];
  for (final chunk in chunks) {
    if (seen.add(chunk.verseReference)) {
      ordered.add(chunk.verseReference);
    }
  }
  return ordered;
}

/// Chunk IDs covering the next [verseCount] new verses (not duplicate verses).
List<String> selectChunkIdsForVerseCount({
  required List<MemorizationChunk> passageChunks,
  required List<String> candidateNewChunkIds,
  required int verseCount,
}) {
  if (verseCount <= 0 || candidateNewChunkIds.isEmpty) return [];

  final candidateSet = candidateNewChunkIds.toSet();
  final versesInOrder = <String>[];
  for (final chunk in passageChunks) {
    if (!candidateSet.contains(chunk.id)) continue;
    if (!versesInOrder.contains(chunk.verseReference)) {
      versesInOrder.add(chunk.verseReference);
    }
  }

  final selectedVerses = versesInOrder.take(verseCount).toSet();
  return passageChunks
      .where(
        (c) =>
            candidateSet.contains(c.id) &&
            selectedVerses.contains(c.verseReference),
      )
      .map((c) => c.id)
      .toList();
}

/// Filters chunks to those at or after [startVerseReference].
List<MemorizationChunk> chunksAtOrAfterVerse(
  List<MemorizationChunk> chunks,
  String startVerseReference,
) {
  return chunks
      .where((c) => isVerseAtOrAfter(c.verseReference, startVerseReference))
      .toList();
}
