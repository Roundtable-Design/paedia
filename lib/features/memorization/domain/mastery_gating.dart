/// Drill types in the memorization module.
enum DrillType {
  tapToReveal,
  listen,
  shadow,
  wordBankEasy,
  reorder,
  firstLetter,
  wordBankHard,
  fullRecite,
  voiceRecite,
  cumulativeChain,
}

/// Returns whether a drill is available at the given [masteryLevel] (0–5).
bool isDrillAllowed(int masteryLevel, DrillType drill) {
  final level = masteryLevel.clamp(0, 5);
  switch (drill) {
    case DrillType.tapToReveal:
    case DrillType.listen:
      return level >= 0;
    case DrillType.shadow:
    case DrillType.wordBankEasy:
      return level >= 2;
    case DrillType.reorder:
    case DrillType.firstLetter:
      return level >= 3;
    case DrillType.wordBankHard:
    case DrillType.fullRecite:
      return level >= 4;
    case DrillType.voiceRecite:
      return level >= 2;
    case DrillType.cumulativeChain:
      return level >= 1;
  }
}

/// Mastery level after a successful drill completion.
int masteryAfterSuccess(int currentLevel) => (currentLevel + 1).clamp(0, 5);

/// Mastery level after an SRS "Again" rating.
int masteryAfterAgain(int currentLevel) => (currentLevel - 1).clamp(0, 5);
