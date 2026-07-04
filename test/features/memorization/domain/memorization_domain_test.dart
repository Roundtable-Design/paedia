import 'package:flutter_test/flutter_test.dart';
import 'package:paedia/features/memorization/domain/mastery_gating.dart';
import 'package:paedia/features/memorization/domain/memory_health.dart';
import 'package:paedia/features/memorization/domain/session_composer.dart';
import 'package:paedia/features/memorization/domain/srs_scheduler.dart';
import 'package:paedia/features/memorization/domain/streak_calculator.dart';

void main() {
  group('applySrsRating', () {
    test('good advances through interval ladder', () {
      final now = DateTime(2026, 6, 1);
      var state = const SrsState();
      state = applySrsRating(state, SrsRating.good, now);
      expect(state.intervalDays, 1);
      state = applySrsRating(state, SrsRating.good, now);
      expect(state.intervalDays, 3);
    });

    test('again resets to one day', () {
      final state = applySrsRating(
        const SrsState(intervalDays: 30, reviewCount: 4),
        SrsRating.again,
        DateTime(2026, 6, 1),
      );
      expect(state.intervalDays, 1);
    });
  });

  group('isDrillAllowed', () {
    test('tap to reveal allowed at level 0', () {
      expect(isDrillAllowed(0, DrillType.tapToReveal), isTrue);
    });

    test('full recite requires level 4', () {
      expect(isDrillAllowed(3, DrillType.fullRecite), isFalse);
      expect(isDrillAllowed(4, DrillType.fullRecite), isTrue);
    });
  });

  group('composeSession', () {
    test('prioritizes reviews then new chunks', () {
      final session = composeSession(
        preset: SessionPreset.standard,
        dueReviewChunkIds: ['r1', 'r2'],
        newChunkIds: ['n1'],
        currentVerseReference: 'Matthew 5:3',
      );
      expect(session.chunks.first.chunkId, 'r1');
      expect(session.chunks.last.chunkId, 'n1');
      expect(session.includesCumulativeChain, isTrue);
    });
  });

  group('newVersesForPace', () {
    test('deep adds extra slot', () {
      expect(newVersesForPace(1, SessionPreset.deep), 2);
    });
  });

  group('updateStreak', () {
    test('increments on consecutive days', () {
      final updated = updateStreak(
        StreakState(current: 2, lastSessionDate: DateTime(2026, 6, 1)),
        DateTime(2026, 6, 2),
        const Duration(minutes: 5),
      );
      expect(updated.current, 3);
    });

    test('ignores sessions shorter than 3 minutes', () {
      final updated = updateStreak(
        const StreakState(current: 2),
        DateTime(2026, 6, 2),
        const Duration(minutes: 1),
      );
      expect(updated.current, 2);
    });
  });

  group('memoryHealthScore', () {
    test('returns zero for empty progress', () {
      expect(memoryHealthScore([]), 0);
    });

    test('counts chunks at mastery 4+ with interval > 14d', () {
      final score = memoryHealthScore([
        const ChunkProgressSnapshot(masteryLevel: 4, srsIntervalDays: 30),
        const ChunkProgressSnapshot(masteryLevel: 2, srsIntervalDays: 30),
      ]);
      expect(score, 50);
    });
  });
}
