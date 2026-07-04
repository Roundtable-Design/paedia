import 'package:flutter_test/flutter_test.dart';
import 'package:paedia/features/memorization/domain/scripture_ref.dart';

import '../../../helpers/memorization_fixtures.dart';

void main() {
  group('parseVerseReference', () {
    test('parses Matthew 5:12', () {
      final ref = parseVerseReference('Matthew 5:12');
      expect(ref?.book, 'Matthew');
      expect(ref?.chapter, 5);
      expect(ref?.verse, 12);
    });
  });

  group('selectChunkIdsForVerseCount', () {
    test('pace 2 selects two distinct verses not duplicate chunks', () {
      final passage = multiVerseFixturePassage();
      final allIds = passage.chunks.map((c) => c.id).toList();

      final selected = selectChunkIdsForVerseCount(
        passageChunks: passage.chunks,
        candidateNewChunkIds: allIds,
        verseCount: 2,
      );

      final verses =
          selected.map((id) => passage.chunkById(id)!.verseReference).toSet();
      expect(verses.length, 2);
      expect(verses, contains('Matthew 5:1'));
      expect(verses, contains('Matthew 5:2'));
      expect(selected.length, 3);
    });
  });

  group('isVerseAtOrAfter', () {
    test('filters later verses', () {
      expect(isVerseAtOrAfter('Matthew 5:13', 'Matthew 5:12'), isTrue);
      expect(isVerseAtOrAfter('Matthew 5:3', 'Matthew 5:12'), isFalse);
    });
  });
}
