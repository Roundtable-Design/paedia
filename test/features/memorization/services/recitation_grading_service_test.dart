import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:paedia/features/memorization/domain/recitation_grade.dart';
import 'package:paedia/features/memorization/domain/text_similarity.dart';
import 'package:paedia/features/memorization/services/recitation_grading_service.dart';

void main() {
  group('RecitationGradingService', () {
    test('local mode never calls API', () async {
      var called = false;
      final client = MockClient((_) async {
        called = true;
        return http.Response('{}', 200);
      });
      final service = RecitationGradingService(
        client: client,
        apiBaseUrl: 'https://example.com',
      );

      final result = await service.grade(
        expected: 'Blessed are the poor in spirit,',
        attempt: 'Blessed are the poor in spirit,',
        mode: GradingMode.local,
      );

      expect(called, isFalse);
      expect(result.verdict, LocalRecitationVerdict.correct);
      expect(result.usedAi, isFalse);
    });

    test('hybrid skips API for clear correct', () async {
      var called = false;
      final client = MockClient((_) async {
        called = true;
        return http.Response('{}', 200);
      });
      final service = RecitationGradingService(
        client: client,
        apiBaseUrl: 'https://example.com',
      );

      await service.grade(
        expected: 'Blessed are the poor in spirit,',
        attempt: 'blessed are the poor in spirit',
        mode: GradingMode.hybrid,
      );

      expect(called, isFalse);
    });

    test('hybrid falls back on API failure', () async {
      final client = MockClient((_) async => http.Response('error', 500));
      final service = RecitationGradingService(
        client: client,
        apiBaseUrl: 'https://example.com',
      );

      final result = await service.grade(
        expected: 'Blessed are the poor in spirit,',
        attempt: 'Blessed are poor spirit',
        mode: GradingMode.hybrid,
      );

      expect(result.usedAi, isFalse);
      expect(result.feedback, contains('offline grading'));
    });

    test('ai mode uses API on success', () async {
      final client = MockClient((_) async {
        return http.Response(
          '{"verdict":"correct","similarity":0.95,"feedback":"Great!"}',
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final service = RecitationGradingService(
        client: client,
        apiBaseUrl: 'https://example.com',
      );

      final result = await service.grade(
        expected: 'text',
        attempt: 'text',
        mode: GradingMode.ai,
      );

      expect(result.usedAi, isTrue);
      expect(result.verdict, LocalRecitationVerdict.correct);
    });
  });
}
