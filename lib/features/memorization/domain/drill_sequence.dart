import 'mastery_gating.dart';
import 'package:paedia/features/memorization/data/memorization_preferences.dart';

/// Ordered drills for one chunk in a session.
List<DrillType> buildDrillSequence({
  required int masteryLevel,
  required bool isReview,
  Set<DrillType>? enabledDrills,
}) {
  final allowed = enabledDrills ?? MemorizationPreferences.kDefaultEnabledDrills;
  final steps = <DrillType>[];

  void addIfAllowed(DrillType drill, bool masteryOk) {
    if (!allowed.contains(drill)) return;
    if (!masteryOk) return;
    steps.add(drill);
  }

  addIfAllowed(DrillType.listen, isDrillAllowed(masteryLevel, DrillType.listen));
  addIfAllowed(
    DrillType.tapToReveal,
    isDrillAllowed(masteryLevel, DrillType.tapToReveal),
  );
  addIfAllowed(
    DrillType.wordBankEasy,
    isDrillAllowed(masteryLevel, DrillType.wordBankEasy),
  );
  addIfAllowed(
    DrillType.firstLetter,
    isDrillAllowed(masteryLevel, DrillType.firstLetter),
  );
  addIfAllowed(
    DrillType.reorder,
    isDrillAllowed(masteryLevel, DrillType.reorder),
  );

  if (allowed.contains(DrillType.fullRecite) &&
      (isDrillAllowed(masteryLevel, DrillType.fullRecite) ||
          (!isReview && masteryLevel >= 1))) {
    steps.add(DrillType.fullRecite);
  }

  if (allowed.contains(DrillType.voiceRecite) &&
      (isDrillAllowed(masteryLevel, DrillType.voiceRecite) ||
          masteryLevel >= 2)) {
    steps.add(DrillType.voiceRecite);
  }

  if (steps.isEmpty) {
    return [DrillType.listen, DrillType.tapToReveal];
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
