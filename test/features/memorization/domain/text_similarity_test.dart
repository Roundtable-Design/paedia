import 'package:flutter_test/flutter_test.dart';
import 'package:paedia/features/memorization/domain/drill_sequence.dart';
import 'package:paedia/features/memorization/domain/mastery_gating.dart';
import 'package:paedia/features/memorization/domain/text_similarity.dart';

void main() {
  group('normalizeScriptureText', () {
    test('strips punctuation and lowercases', () {
      expect(
        normalizeScriptureText('Blessed are the poor in spirit,'),
        'blessed are the poor in spirit',
      );
    });
  });

  group('scriptureSimilarityScore', () {
    test('exact match returns 1', () {
      const text = 'Blessed are the poor in spirit,';
      expect(scriptureSimilarityScore(text, text), 1);
    });

    test('minor differences score high', () {
      final score = scriptureSimilarityScore(
        'Blessed are the poor in spirit,',
        'blessed are the poor in spirit',
      );
      expect(score, greaterThan(0.9));
    });

    test('wrong text scores low', () {
      final score = scriptureSimilarityScore(
        'Blessed are the poor in spirit,',
        'Happy are those who mourn',
      );
      expect(score, lessThan(0.5));
    });
  });

  group('localVerdictFromScore', () {
    test('thresholds', () {
      expect(localVerdictFromScore(0.95), LocalRecitationVerdict.correct);
      expect(localVerdictFromScore(0.8), LocalRecitationVerdict.close);
      expect(localVerdictFromScore(0.5), LocalRecitationVerdict.incorrect);
    });
  });

  group('shouldEscalateToAi', () {
    test('borderline scores escalate', () {
      expect(shouldEscalateToAi(0.7), isTrue);
      expect(shouldEscalateToAi(0.95), isFalse);
      expect(shouldEscalateToAi(0.4), isFalse);
    });
  });

  group('firstLetterPrompt', () {
    test('masks words', () {
      expect(
        firstLetterPrompt('Blessed are'),
        'B****** a**',
      );
    });
  });

  group('buildDrillSequence', () {
    test('new chunk at level 0 gets listen and tap', () {
      final steps = buildDrillSequence(masteryLevel: 0, isReview: false);
      expect(steps, contains(DrillType.listen));
      expect(steps, contains(DrillType.tapToReveal));
      expect(steps, isNot(contains(DrillType.fullRecite)));
    });

    test('level 4 unlocks full recite', () {
      final steps = buildDrillSequence(masteryLevel: 4, isReview: true);
      expect(steps, contains(DrillType.fullRecite));
    });
  });
}
