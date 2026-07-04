import 'package:flutter_test/flutter_test.dart';
import 'package:paedia/features/memorization/data/memorization_voice_settings.dart';

void main() {
  test('MemorizationVoiceSettings round-trips through JSON', () {
    const settings = MemorizationVoiceSettings(
      mode: MemorizationAudioMode.ai,
      voiceId: 'nova',
    );

    final restored = MemorizationVoiceSettings.fromJson(settings.toJson());

    expect(restored, settings);
  });
}
