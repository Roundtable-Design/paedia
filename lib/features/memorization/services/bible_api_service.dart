import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/domain/scripture_ref.dart';

/// Fetches scripture from bible-api.com (WEB, public domain).
class BibleApiService {
  BibleApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _baseUrl = 'https://bible-api.com';

  Future<MemorizationPassage> fetchPassage({
    required String passageId,
    required String bookApiName,
    required String bookDisplayName,
    required int chapter,
    required int verseStart,
    required int verseEnd,
  }) async {
    final query = verseStart == verseEnd
        ? '$bookApiName+$chapter:$verseStart'
        : '$bookApiName+$chapter:$verseStart-$verseEnd';
    final uri = Uri.parse('$_baseUrl/$query');
    final response = await _client.get(uri);
    if (response.statusCode != 200) {
      throw Exception('Bible API error ${response.statusCode}');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final verses = json['verses'] as List<dynamic>? ?? [];
    if (verses.isEmpty) {
      throw Exception('No verses returned for $query');
    }

    final translation =
        json['translation_name'] as String? ?? 'World English Bible';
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

    final ref = parseVerseReference(chunks.first.verseReference);
    final title = ref != null
        ? '$bookDisplayName ${ref.chapter}:$verseStart${verseEnd != verseStart ? '-$verseEnd' : ''}'
        : bookDisplayName;

    return MemorizationPassage(
      passageId: passageId,
      title: title,
      translation: translation,
      copyright:
          'Scripture from $translation via bible-api.com (public domain).',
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
