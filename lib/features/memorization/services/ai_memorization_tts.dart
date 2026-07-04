import 'package:audioplayers/audioplayers.dart';

import 'package:paedia/features/memorization/data/memorization_voice_settings.dart';
import 'package:paedia/features/memorization/services/memorization_audio_service.dart';
import 'package:paedia/features/memorization/services/memorization_tts.dart';
import 'package:paedia/features/memorization/services/memorization_tts_platform.dart';

/// High-quality narration using cached AI-generated MP3 audio.
class AiMemorizationTts implements MemorizationTts {
  AiMemorizationTts({
    required MemorizationAudioService audioService,
    required MemorizationVoiceSettings voiceSettings,
    MemorizationTts? fallback,
  })  : _audioService = audioService,
        _voiceSettings = voiceSettings,
        _fallback = fallback ?? createPlatformMemorizationTts();

  final MemorizationAudioService _audioService;
  final MemorizationVoiceSettings _voiceSettings;
  final MemorizationTts _fallback;
  final AudioPlayer _player = AudioPlayer();

  @override
  Future<void> speak(String text, {String? cacheKey}) async {
    final key = cacheKey ?? text;
    try {
      final bytes = await _audioService.getChunkAudio(
        text: text,
        voiceId: _voiceSettings.voiceId,
        cacheKey: key,
      );
      await _player.stop();
      await _player.play(BytesSource(bytes));
      await _player.onPlayerComplete.first;
    } catch (_) {
      await _fallback.speak(text, cacheKey: cacheKey);
    }
  }

  @override
  Future<void> stop() async {
    await _player.stop();
    await _fallback.stop();
  }

  void dispose() {
    _player.dispose();
  }
}
