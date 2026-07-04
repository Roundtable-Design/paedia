import 'package:flutter_test/flutter_test.dart';
import 'package:paedia/features/memorization/domain/session_composer.dart';

void main() {
  group('newVersesForPace', () {
    test('standard preset uses pace directly', () {
      expect(newVersesForPace(1, SessionPreset.standard), 1);
      expect(newVersesForPace(2, SessionPreset.standard), 2);
    });

    test('deep preset adds one slot', () {
      expect(newVersesForPace(1, SessionPreset.deep), 2);
      expect(newVersesForPace(2, SessionPreset.deep), 3);
    });
  });

  group('composeSession', () {
    test('includes all supplied new chunk ids', () {
      final session = composeSession(
        preset: SessionPreset.standard,
        dueReviewChunkIds: [],
        newChunkIds: ['n1', 'n2', 'n3'],
        currentVerseReference: 'Matthew 5:3',
      );
      expect(session.chunks.length, 3);
      expect(session.chunks.map((c) => c.chunkId), ['n1', 'n2', 'n3']);
    });
  });
}
