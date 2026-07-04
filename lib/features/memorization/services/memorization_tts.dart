import 'package:flutter_tts/flutter_tts.dart';

/// Text-to-speech for memorization listen drills.
abstract class MemorizationTts {
  Future<void> speak(String text);
  Future<void> stop();
}

class FlutterMemorizationTts implements MemorizationTts {
  FlutterMemorizationTts() : _tts = FlutterTts();

  final FlutterTts _tts;
  var _initialized = false;

  Future<void> _ensureInit() async {
    if (_initialized) return;
    await _tts.setSpeechRate(0.45);
    _initialized = true;
  }

  @override
  Future<void> speak(String text) async {
    await _ensureInit();
    await _tts.speak(text);
  }

  @override
  Future<void> stop() async {
    await _tts.stop();
  }
}

class NoopMemorizationTts implements MemorizationTts {
  @override
  Future<void> speak(String text) async {}

  @override
  Future<void> stop() async {}
}
