import 'mastery_gating.dart';

/// Ordered drills for one chunk in a session.
List<DrillType> buildDrillSequence({
  required int masteryLevel,
  required bool isReview,
}) {
  final steps = <DrillType>[
    DrillType.listen,
    DrillType.tapToReveal,
  ];

  if (isDrillAllowed(masteryLevel, DrillType.wordBankEasy)) {
    steps.add(DrillType.wordBankEasy);
  }

  if (isDrillAllowed(masteryLevel, DrillType.firstLetter)) {
    steps.add(DrillType.firstLetter);
  }

  if (isDrillAllowed(masteryLevel, DrillType.reorder)) {
    steps.add(DrillType.reorder);
  }

  if (isDrillAllowed(masteryLevel, DrillType.fullRecite) ||
      (!isReview && masteryLevel >= 1)) {
    steps.add(DrillType.fullRecite);
  }

  if (isDrillAllowed(masteryLevel, DrillType.voiceRecite) ||
      masteryLevel >= 2) {
    steps.add(DrillType.voiceRecite);
  }

  return steps;
}

String drillTypeLabel(DrillType type) {
  switch (type) {
    case DrillType.listen:
      return 'Listen';
    case DrillType.tapToReveal:
      return 'Tap to reveal';
    case DrillType.shadow:
      return 'Shadow';
    case DrillType.wordBankEasy:
      return 'Word bank';
    case DrillType.reorder:
      return 'Reorder';
    case DrillType.firstLetter:
      return 'Type it';
    case DrillType.wordBankHard:
      return 'Word bank (hard)';
    case DrillType.fullRecite:
      return 'Recite';
    case DrillType.voiceRecite:
      return 'Speak it';
    case DrillType.cumulativeChain:
      return 'Cumulative chain';
  }
}
