/// How memorization audio is produced.
enum MemorizationAudioMode {
  /// Browser / OS text-to-speech (free, lower quality).
  device,

  /// OpenAI voices via Paedia API (generated once, cached locally).
  ai,
}

/// A selectable AI narration voice (OpenAI TTS).
class AiVoiceOption {
  const AiVoiceOption({
    required this.id,
    required this.label,
    required this.description,
  });

  final String id;
  final String label;
  final String description;
}

const kAiVoiceOptions = [
  AiVoiceOption(
    id: 'nova',
    label: 'Nova',
    description: 'Warm and clear (recommended)',
  ),
  AiVoiceOption(
    id: 'alloy',
    label: 'Alloy',
    description: 'Neutral and balanced',
  ),
  AiVoiceOption(
    id: 'shimmer',
    label: 'Shimmer',
    description: 'Bright and expressive',
  ),
  AiVoiceOption(
    id: 'echo',
    label: 'Echo',
    description: 'Calm male voice',
  ),
  AiVoiceOption(
    id: 'fable',
    label: 'Fable',
    description: 'Expressive British tone',
  ),
  AiVoiceOption(
    id: 'onyx',
    label: 'Onyx',
    description: 'Deep and steady',
  ),
  AiVoiceOption(
    id: 'coral',
    label: 'Coral',
    description: 'Friendly and natural',
  ),
  AiVoiceOption(
    id: 'sage',
    label: 'Sage',
    description: 'Measured and thoughtful',
  ),
];

AiVoiceOption? aiVoiceOptionById(String id) {
  for (final option in kAiVoiceOptions) {
    if (option.id == id) return option;
  }
  return null;
}

/// User preferences for listen / earbud audio.
class MemorizationVoiceSettings {
  const MemorizationVoiceSettings({
    this.mode = MemorizationAudioMode.ai,
    this.voiceId = 'nova',
  });

  factory MemorizationVoiceSettings.fromJson(Map<String, dynamic> json) {
    final modeName = json['mode'] as String? ?? 'ai';
    return MemorizationVoiceSettings(
      mode: MemorizationAudioMode.values.firstWhere(
        (m) => m.name == modeName,
        orElse: () => MemorizationAudioMode.ai,
      ),
      voiceId: json['voiceId'] as String? ?? 'nova',
    );
  }

  final MemorizationAudioMode mode;
  final String voiceId;

  Map<String, dynamic> toJson() => {
        'mode': mode.name,
        'voiceId': voiceId,
      };

  MemorizationVoiceSettings copyWith({
    MemorizationAudioMode? mode,
    String? voiceId,
  }) {
    return MemorizationVoiceSettings(
      mode: mode ?? this.mode,
      voiceId: voiceId ?? this.voiceId,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is MemorizationVoiceSettings &&
      mode == other.mode &&
      voiceId == other.voiceId;

  @override
  int get hashCode => Object.hash(mode, voiceId);
}
