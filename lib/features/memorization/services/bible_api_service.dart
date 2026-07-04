import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/domain/scripture_ref.dart';

/// Fetches scripture via Paedia API proxy (YouVersion NIV).
class BibleApiService {
  BibleApiService({http.Client? client, String? apiBaseUrl})
      : _client = client ?? http.Client(),
        _apiBaseUrl = apiBaseUrl ?? _defaultApiBase();

  final http.Client _client;
  final String _apiBaseUrl;

  static String _defaultApiBase() {
    if (kIsWeb) return Uri.base.origin;
    return const String.fromEnvironment(
      'GRADING_API_BASE',
      defaultValue: 'https://staging.paedia.co',
    );
  }

  Future<MemorizationPassage> fetchPassage({
    required String passageId,
    required String bookApiName,
    required String bookDisplayName,
    required int chapter,
    required int verseStart,
    required int verseEnd,
  }) async {
    final uri =
        Uri.parse('$_apiBaseUrl/api/memorization/fetch-passage').replace(
      queryParameters: {
        'bookId': bookApiName,
        'bookName': bookDisplayName,
        'chapter': '$chapter',
        'verseStart': '$verseStart',
        'verseEnd': '$verseEnd',
      },
    );

    final response = await _client.get(uri);
    if (response.statusCode != 200) {
      throw Exception(
          'Bible API error ${response.statusCode}: ${response.body}');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final verses = json['verses'] as List<dynamic>? ?? [];
    if (verses.isEmpty) {
      throw Exception(
          'No verses returned for $bookDisplayName $chapter:$verseStart-$verseEnd');
    }

    final translation =
        json['translation_name'] as String? ?? 'New International Version';
    final copyright = json['copyright'] as String? ??
        'Scripture quotations marked NIV are from THE HOLY BIBLE, NEW INTERNATIONAL VERSION®. Copyright © 1973, 1978, 1984, 2011 by Biblica, Inc. Used by permission.';
    final chunks = <MemorizationChunk>[];
    var passageIndex = 0;

    for (final verseJson in verses) {
      final verseMap = verseJson as Map<String, dynamic>;
      final book = verseMap['book_name'] as String? ?? bookDisplayName;
      final ch = verseMap['chapter'] as int? ?? chapter;
      final verseNum = verseMap['verse'] as int? ?? verseStart;
      final text = (verseMap['text'] as String? ?? '').trim();
      if (text.isEmpty) continue;

      final phraseChunks = _splitVerseIntoPhrases(text);
      for (var i = 0; i < phraseChunks.length; i++) {
        final phrase = phraseChunks[i];
        chunks.add(
          MemorizationChunk(
            id: '${passageId}_$ch${verseNum}_$i',
            passageId: passageId,
            chapter: ch,
            sectionId: 'ch$ch',
            verseReference: '$book $ch:$verseNum',
            chunkIndexInVerse: i,
            chunkIndexInPassage: passageIndex++,
            text: phrase,
            audioText: phrase,
            wordCount: phrase.split(RegExp(r'\s+')).length,
            tags: const [],
          ),
        );
      }
    }

    final title = json['title'] as String? ??
        '$bookDisplayName $chapter:$verseStart${verseEnd != verseStart ? '-$verseEnd' : ''}';

    return MemorizationPassage(
      passageId: passageId,
      title: title,
      translation: translation,
      copyright: '$copyright\n\nScripture provided by YouVersion Platform.',
      chunks: chunks,
    );
  }

  List<String> _splitVerseIntoPhrases(String text) {
    final words =
        text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.length <= 10) return [text];
    final phrases = <String>[];
    for (var i = 0; i < words.length; i += 8) {
      final end = i + 8 > words.length ? words.length : i + 8;
      phrases.add(words.sublist(i, end).join(' '));
    }
    return phrases;
  }
}
