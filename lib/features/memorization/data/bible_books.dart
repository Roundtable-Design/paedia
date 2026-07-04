import 'dart:convert';

import 'package:flutter/services.dart';

/// Metadata for a Bible book.
class BibleBook {
  const BibleBook({
    required this.id,
    required this.name,
    required this.chapters,
    required this.testament,
  });

  factory BibleBook.fromJson(Map<String, dynamic> json) {
    return BibleBook(
      id: json['id'] as String,
      name: json['name'] as String,
      chapters: json['chapters'] as int,
      testament: json['testament'] as String,
    );
  }

  final String id;
  final String name;
  final int chapters;
  final String testament;
}

Future<List<BibleBook>> loadBibleBooks() async {
  final raw = await rootBundle.loadString('assets/jsons/bible_books.json');
  final json = jsonDecode(raw) as Map<String, dynamic>;
  return (json['books'] as List<dynamic>)
      .map((e) => BibleBook.fromJson(e as Map<String, dynamic>))
      .toList();
}

/// User-selected custom Bible range stored in progress.
class CustomPassageSpec {
  const CustomPassageSpec({
    required this.bookId,
    required this.bookName,
    required this.chapter,
    required this.verseStart,
    required this.verseEnd,
  });

  factory CustomPassageSpec.fromJson(Map<String, dynamic> json) {
    return CustomPassageSpec(
      bookId: json['bookId'] as String,
      bookName: json['bookName'] as String,
      chapter: json['chapter'] as int,
      verseStart: json['verseStart'] as int,
      verseEnd: json['verseEnd'] as int,
    );
  }

  final String bookId;
  final String bookName;
  final int chapter;
  final int verseStart;
  final int verseEnd;

  String get passageId => 'custom_${bookId}_$chapter';

  String get startVerseReference => '$bookName $chapter:$verseStart';

  Map<String, dynamic> toJson() => {
        'bookId': bookId,
        'bookName': bookName,
        'chapter': chapter,
        'verseStart': verseStart,
        'verseEnd': verseEnd,
      };

  @override
  bool operator ==(Object other) =>
      other is CustomPassageSpec &&
      bookId == other.bookId &&
      bookName == other.bookName &&
      chapter == other.chapter &&
      verseStart == other.verseStart &&
      verseEnd == other.verseEnd;

  @override
  int get hashCode =>
      Object.hash(bookId, bookName, chapter, verseStart, verseEnd);
}
