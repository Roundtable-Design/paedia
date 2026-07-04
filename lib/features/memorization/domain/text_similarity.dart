/// Normalizes scripture text for fuzzy comparison.
String normalizeScriptureText(String input) {
  return input
      .toLowerCase()
      .replaceAll(RegExp(r'[^\w\s]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

/// Levenshtein edit distance between two strings.
int levenshteinDistance(String a, String b) {
  if (a == b) return 0;
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;

  final rows = a.length + 1;
  final cols = b.length + 1;
  final matrix = List.generate(rows, (_) => List<int>.filled(cols, 0));

  for (var i = 0; i < rows; i++) {
    matrix[i][0] = i;
  }
  for (var j = 0; j < cols; j++) {
    matrix[0][j] = j;
  }

  for (var i = 1; i < rows; i++) {
    for (var j = 1; j < cols; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      matrix[i][j] = [
        matrix[i - 1][j] + 1,
        matrix[i][j - 1] + 1,
        matrix[i - 1][j - 1] + cost,
      ].reduce((x, y) => x < y ? x : y);
    }
  }

  return matrix[a.length][b.length];
}

/// Similarity score 0.0–1.0 (1.0 = identical after normalization).
double scriptureSimilarityScore(String expected, String attempt) {
  final a = normalizeScriptureText(expected);
  final b = normalizeScriptureText(attempt);
  if (a.isEmpty && b.isEmpty) return 1;
  if (a.isEmpty || b.isEmpty) return 0;
  final distance = levenshteinDistance(a, b);
  final maxLen = a.length > b.length ? a.length : b.length;
  return 1 - (distance / maxLen);
}

/// Verdict from a local similarity score (no API cost).
enum LocalRecitationVerdict { correct, close, incorrect }

LocalRecitationVerdict localVerdictFromScore(double score) {
  if (score >= 0.9) return LocalRecitationVerdict.correct;
  if (score >= 0.72) return LocalRecitationVerdict.close;
  return LocalRecitationVerdict.incorrect;
}

/// Whether a borderline score should be escalated to AI grading (hybrid mode).
bool shouldEscalateToAi(double score) => score >= 0.55 && score < 0.92;

/// First-letter prompt for typer drills (e.g. "B***** a** t**").
String firstLetterPrompt(String text) {
  return text.split(RegExp(r'\s+')).map((word) {
    if (word.isEmpty) return '';
    final letters = word.replaceAll(RegExp(r'[^\w]'), '');
    if (letters.isEmpty) return word;
    final first = letters[0];
    final rest = letters.length > 1 ? '*' * (letters.length - 1) : '';
    final suffix = word.endsWith(',') ? ',' : (word.endsWith('.') ? '.' : '');
    return '$first$rest$suffix';
  }).join(' ');
}
