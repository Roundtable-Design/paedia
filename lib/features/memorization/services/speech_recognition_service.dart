import 'package:speech_to_text/speech_to_text.dart' as stt;

/// Wraps speech-to-text for voice recitation drills.
class SpeechRecognitionService {
  SpeechRecognitionService() : _speech = stt.SpeechToText();

  final stt.SpeechToText _speech;
  var _initialized = false;

  Future<bool> initialize() async {
    if (_initialized) return true;
    _initialized = await _speech.initialize();
    return _initialized;
  }

  bool get isAvailable => _speech.isAvailable;

  Future<String?> listenOnce({
    Duration listenFor = const Duration(seconds: 30),
  }) async {
    if (!await initialize()) return null;

    var heard = '';
    final done = await _speech.listen(
      onResult: (result) => heard = result.recognizedWords,
      listenFor: listenFor,
      pauseFor: const Duration(seconds: 3),
      localeId: 'en_US',
    );
    if (!done) return null;

    while (_speech.isListening) {
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }

    return heard.trim().isEmpty ? null : heard.trim();
  }

  Future<void> stop() async {
    if (_speech.isListening) {
      await _speech.stop();
    }
  }
}
