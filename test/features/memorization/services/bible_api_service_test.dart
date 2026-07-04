import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:paedia/features/memorization/services/bible_api_service.dart';

class _FakeClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final body = jsonEncode({
      'translation_name': 'New International Version',
      'copyright': 'NIV copyright notice',
      'title': 'Matthew 5:1-2',
      'verses': [
        {
          'book_name': 'Matthew',
          'chapter': 5,
          'verse': 1,
          'text':
              'Now when Jesus saw the crowds, he went up on a mountainside and sat down.',
        },
        {
          'book_name': 'Matthew',
          'chapter': 5,
          'verse': 2,
          'text': 'His disciples came to him,',
        },
      ],
    });
    return http.StreamedResponse(
      Stream.value(utf8.encode(body)),
      200,
      headers: {'content-type': 'application/json'},
      request: request,
    );
  }
}

void main() {
  test('fetchPassage maps YouVersion proxy response into chunks', () async {
    final service = BibleApiService(
      client: _FakeClient(),
      apiBaseUrl: 'https://example.com',
    );

    final passage = await service.fetchPassage(
      passageId: 'matthew-5',
      bookApiName: 'matthew',
      bookDisplayName: 'Matthew',
      chapter: 5,
      verseStart: 1,
      verseEnd: 2,
    );

    expect(passage.translation, 'New International Version');
    expect(passage.chunks.length, 3);
    expect(passage.chunks.first.verseReference, 'Matthew 5:1');
    expect(passage.chunks[2].verseReference, 'Matthew 5:2');
    expect(passage.copyright, contains('YouVersion'));
  });
}
