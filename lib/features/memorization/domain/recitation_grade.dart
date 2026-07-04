import 'srs_scheduler.dart';
import 'text_similarity.dart';

/// How typer / recite answers are graded.
enum GradingMode {
  local,
  hybrid,
  ai,
}

/// Result of grading a user's typed attempt.
class RecitationGradeResult {
  const RecitationGradeResult({
    required this.verdict,
    required this.similarity,
    required this.feedback,
    required this.usedAi,
    this.improvementTips = const [],
    this.transcript,
  });

  final LocalRecitationVerdict verdict;
  final double similarity;
  final String feedback;
  final bool usedAi;
  final List<String> improvementTips;
  final String? transcript;

  SrsRating suggestedSrsRating() {
    switch (verdict) {
      case LocalRecitationVerdict.correct:
        return SrsRating.good;
      case LocalRecitationVerdict.close:
        return SrsRating.hard;
      case LocalRecitationVerdict.incorrect:
        return SrsRating.again;
    }
  }
}
