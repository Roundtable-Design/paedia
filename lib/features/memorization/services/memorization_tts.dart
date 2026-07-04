import 'package:paedia/features/memorization/services/memorization_tts_platform.dart';

/// Text-to-speech for memorization listen drills.
abstract class MemorizationTts {
  Future<void> speak(String text);
  Future<void> stop();
}

MemorizationTts createMemorizationTts() => createPlatformMemorizationTts();

class NoopMemorizationTts implements MemorizationTts {
  @override
  Future<void> speak(String text) async {}

  @override
  Future<void> stop() async {}
}
