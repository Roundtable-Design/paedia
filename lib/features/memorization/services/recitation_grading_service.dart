import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'package:paedia/features/memorization/domain/recitation_grade.dart';
import 'package:paedia/features/memorization/domain/text_similarity.dart';

/// Grades typed scripture attempts locally and optionally via Vercel AI API.
class RecitationGradingService {
  RecitationGradingService({http.Client? client, String? apiBaseUrl})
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

  Future<RecitationGradeResult> grade({
    required String expected,
    required String attempt,
    required GradingMode mode,
  }) async {
    final localScore = scriptureSimilarityScore(expected, attempt);
    final localVerdict = localVerdictFromScore(localScore);

    if (mode == GradingMode.local) {
      return _localResult(localScore, localVerdict);
    }

    if (mode == GradingMode.hybrid && !shouldEscalateToAi(localScore)) {
      return _localResult(localScore, localVerdict);
    }

    try {
      final ai = await _gradeWithApi(expected, attempt);
      return ai;
    } catch (_) {
      return _localResult(localScore, localVerdict, fallback: true);
    }
  }

  RecitationGradeResult _localResult(
    double score,
    LocalRecitationVerdict verdict, {
    bool fallback = false,
  }) {
    final feedback = switch (verdict) {
      LocalRecitationVerdict.correct => 'Well done — that matches closely.',
      LocalRecitationVerdict.close =>
        'Close! Review the exact wording and try again.',
      LocalRecitationVerdict.incorrect =>
        'Not quite — tap reveal to review, then retry.',
    };
    return RecitationGradeResult(
      verdict: verdict,
      similarity: score,
      feedback: fallback ? '$feedback (offline grading)' : feedback,
      usedAi: false,
      improvementTips: _localTips(verdict, expected: '', attempt: ''),
    );
  }

  List<String> _localTips(
    LocalRecitationVerdict verdict, {
    required String expected,
    required String attempt,
  }) {
    if (verdict == LocalRecitationVerdict.correct) return const [];
    return const ['Listen again, then retry focusing on exact wording.'];
  }

  Future<RecitationGradeResult> gradeVoice({
    required String expected,
    required String transcript,
  }) async {
    final localScore = scriptureSimilarityScore(expected, transcript);
    final localVerdict = localVerdictFromScore(localScore);

    try {
      return await _gradeWithApi(
        expected,
        transcript,
        voiceMode: true,
        localFallbackScore: localScore,
        localFallbackVerdict: localVerdict,
      );
    } catch (_) {
      return RecitationGradeResult(
        verdict: localVerdict,
        similarity: localScore,
        feedback: 'Graded offline from speech transcript.',
        usedAi: false,
        improvementTips:
            _localTips(localVerdict, expected: expected, attempt: transcript),
        transcript: transcript,
      );
    }
  }

  Future<RecitationGradeResult> _gradeWithApi(
    String expected,
    String attempt, {
    bool voiceMode = false,
    double? localFallbackScore,
    LocalRecitationVerdict? localFallbackVerdict,
  }) async {
    final uri = Uri.parse('$_apiBaseUrl/api/memorization/grade-recitation');
    final response = await _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'expected': expected,
        'attempt': attempt,
        if (voiceMode) 'voiceMode': true,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('API ${response.statusCode}');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final verdictName = json['verdict'] as String? ?? 'incorrect';
    final verdict = LocalRecitationVerdict.values.firstWhere(
      (v) => v.name == verdictName,
      orElse: () => LocalRecitationVerdict.incorrect,
    );
    final tips = (json['improvementTips'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const [];

    return RecitationGradeResult(
      verdict: verdict,
      similarity:
          (json['similarity'] as num?)?.toDouble() ?? localFallbackScore ?? 0,
      feedback: json['feedback'] as String? ?? 'Graded.',
      usedAi: true,
      improvementTips: tips,
      transcript: voiceMode ? attempt : null,
    );
  }
}
