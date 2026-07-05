import 'package:paedia/features/memorization/domain/mastery_gating.dart';

/// Default session type when opening Memorize.
enum MemorizationDefaultSessionType { daily, deepWork }

/// How strict deep-work chunk completion must be.
enum DeepWorkPassThreshold { lenient, standard }

/// Granular memorization preferences.
class MemorizationPreferences {
  const MemorizationPreferences({
    this.streakEnabled = true,
    this.enabledDrills = kDefaultEnabledDrills,
    this.showHealthScore = true,
    this.defaultSessionType = MemorizationDefaultSessionType.daily,
    this.deepWorkPassThreshold = DeepWorkPassThreshold.standard,
  });

  factory MemorizationPreferences.fromJson(Map<String, dynamic> json) {
    final drillNames = (json['enabledDrills'] as List<dynamic>?)
            ?.map((e) => e as String)
            .toList() ??
        kDefaultEnabledDrills.map((d) => d.name).toList();
    return MemorizationPreferences(
      streakEnabled: json['streakEnabled'] as bool? ?? true,
      enabledDrills: drillNames
          .map((n) => DrillType.values.byName(n))
          .toSet(),
      showHealthScore: json['showHealthScore'] as bool? ?? true,
      defaultSessionType: MemorizationDefaultSessionType.values.byName(
        json['defaultSessionType'] as String? ??
            MemorizationDefaultSessionType.daily.name,
      ),
      deepWorkPassThreshold: DeepWorkPassThreshold.values.byName(
        json['deepWorkPassThreshold'] as String? ??
            DeepWorkPassThreshold.standard.name,
      ),
    );
  }

  final bool streakEnabled;
  final Set<DrillType> enabledDrills;
  final bool showHealthScore;
  final MemorizationDefaultSessionType defaultSessionType;
  final DeepWorkPassThreshold deepWorkPassThreshold;

  static const kDefaultEnabledDrills = {
    DrillType.listen,
    DrillType.tapToReveal,
    DrillType.wordBankEasy,
    DrillType.firstLetter,
    DrillType.reorder,
    DrillType.fullRecite,
    DrillType.voiceRecite,
  };

  Map<String, dynamic> toJson() => {
        'streakEnabled': streakEnabled,
        'enabledDrills': enabledDrills.map((d) => d.name).toList(),
        'showHealthScore': showHealthScore,
        'defaultSessionType': defaultSessionType.name,
        'deepWorkPassThreshold': deepWorkPassThreshold.name,
      };

  MemorizationPreferences copyWith({
    bool? streakEnabled,
    Set<DrillType>? enabledDrills,
    bool? showHealthScore,
    MemorizationDefaultSessionType? defaultSessionType,
    DeepWorkPassThreshold? deepWorkPassThreshold,
  }) {
    return MemorizationPreferences(
      streakEnabled: streakEnabled ?? this.streakEnabled,
      enabledDrills: enabledDrills ?? this.enabledDrills,
      showHealthScore: showHealthScore ?? this.showHealthScore,
      defaultSessionType: defaultSessionType ?? this.defaultSessionType,
      deepWorkPassThreshold:
          deepWorkPassThreshold ?? this.deepWorkPassThreshold,
    );
  }
}

String sessionPresetLabel(String name) {
  switch (name) {
    case 'quick':
      return 'Quick (~3 min)';
    case 'standard':
      return 'Standard (~8 min)';
    case 'deep':
      return 'Deep (~15 min)';
    default:
      return name;
  }
}

String drillTypeDescription(DrillType type) {
  switch (type) {
    case DrillType.listen:
      return 'Hear the verse read aloud';
    case DrillType.tapToReveal:
      return 'Reveal words one at a time';
    case DrillType.shadow:
      return 'Shadow reading';
    case DrillType.wordBankEasy:
      return 'Fill blanks from a word bank';
    case DrillType.reorder:
      return 'Put phrases in order';
    case DrillType.firstLetter:
      return 'Type from first-letter prompts';
    case DrillType.wordBankHard:
      return 'Harder word bank';
    case DrillType.fullRecite:
      return 'Type from memory';
    case DrillType.voiceRecite:
      return 'Speak aloud with AI feedback';
    case DrillType.cumulativeChain:
      return 'Chain verses together';
  }
}
