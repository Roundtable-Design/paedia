import 'package:paedia/features/memorization/data/bible_books.dart';

/// Resolved scripture reference for API fetch.
class ResolvedScriptureReference {
  const ResolvedScriptureReference({
    required this.bookId,
    required this.bookName,
    required this.chapter,
    required this.verseStart,
    required this.verseEnd,
    required this.displayReference,
  });

  final String bookId;
  final String bookName;
  final int chapter;
  final int verseStart;
  final int verseEnd;
  final String displayReference;
}

/// Resolves flexible user input like "Psalm 23", "Psalms 23:1", "Matt 5:4".
ResolvedScriptureReference? resolveScriptureReference(
  String input,
  List<BibleBook> books,
) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) return null;

  final withVerse = RegExp(r'^(.+?)\s+(\d+):(\d+)(?:\s*[-–]\s*(\d+))?$')
      .firstMatch(trimmed);
  if (withVerse != null) {
    final book = _matchBook(withVerse.group(1)!.trim(), books);
    if (book == null) return null;
    final chapter = int.parse(withVerse.group(2)!);
    final verseStart = int.parse(withVerse.group(3)!);
    final verseEnd =
        withVerse.group(4) != null ? int.parse(withVerse.group(4)!) : verseStart;
    return ResolvedScriptureReference(
      bookId: book.id,
      bookName: book.name,
      chapter: chapter,
      verseStart: verseStart,
      verseEnd: verseEnd,
      displayReference: verseEnd == verseStart
          ? '${book.name} $chapter:$verseStart'
          : '${book.name} $chapter:$verseStart–$verseEnd',
    );
  }

  final chapterOnly = RegExp(r'^(.+?)\s+(\d+)$').firstMatch(trimmed);
  if (chapterOnly != null) {
    final book = _matchBook(chapterOnly.group(1)!.trim(), books);
    if (book == null) return null;
    final chapter = int.parse(chapterOnly.group(2)!);
    return ResolvedScriptureReference(
      bookId: book.id,
      bookName: book.name,
      chapter: chapter,
      verseStart: 1,
      verseEnd: 199,
      displayReference: '${book.name} $chapter',
    );
  }

  return null;
}

BibleBook? _matchBook(String raw, List<BibleBook> books) {
  final normalized = raw.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  for (final book in books) {
    final id = book.id.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final name = book.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    if (normalized == id || normalized == name) return book;
    if (normalized == 'psalm' && id == 'psalms') return book;
    if (normalized == 'psalms' && id == 'psalms') return book;
    if (name.startsWith(normalized) || normalized.startsWith(id)) return book;
  }
  return null;
}

/// Finds a verse in [verses] matching [reference] by parsed book/chapter/verse.
int indexOfVerseReference(List<String> verses, String reference) {
  final target = _parseLoose(reference);
  if (target == null) return verses.indexOf(reference);

  for (var i = 0; i < verses.length; i++) {
    final candidate = _parseLoose(verses[i]);
    if (candidate == null) continue;
    if (candidate.book.toLowerCase() == target.book.toLowerCase() &&
        candidate.chapter == target.chapter &&
        candidate.verse == target.verse) {
      return i;
    }
  }
  return -1;
}

class _LooseRef {
  const _LooseRef({required this.book, required this.chapter, required this.verse});
  final String book;
  final int chapter;
  final int verse;
}

_LooseRef? _parseLoose(String reference) {
  final match = RegExp(r'^(.+?)\s+(\d+):(\d+)$').firstMatch(reference.trim());
  if (match == null) return null;
  return _LooseRef(
    book: match.group(1)!.trim(),
    chapter: int.parse(match.group(2)!),
    verse: int.parse(match.group(3)!),
  );
}
