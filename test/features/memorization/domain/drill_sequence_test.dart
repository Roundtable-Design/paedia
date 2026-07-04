import 'package:flutter_test/flutter_test.dart';
import 'package:paedia/features/memorization/domain/session_composer.dart';

void main() {
  group('newChunksForPace', () {
    test('standard preset uses pace directly', () {
      expect(newChunksForPace(1, SessionPreset.standard), 1);
      expect(newChunksForPace(2, SessionPreset.standard), 2);
    });

    test('deep preset adds one slot', () {
      expect(newChunksForPace(1, SessionPreset.deep), 2);
      expect(newChunksForPace(2, SessionPreset.deep), 3);
    });
  });

  group('composeSession with pace', () {
    test('introduces two new chunks at pace 2', () {
      final session = composeSession(
        preset: SessionPreset.standard,
        dueReviewChunkIds: [],
        newChunkIds: ['n1', 'n2', 'n3'],
        currentVerseReference: 'Matthew 5:3',
        learningPaceVersesPerDay: 2,
      );
      expect(session.chunks.length, 2);
      expect(session.chunks.map((c) => c.chunkId), ['n1', 'n2']);
    });
  });
}
