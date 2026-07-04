import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';

import 'package:paedia/features/memorization/services/memorization_tts.dart';
import 'package:paedia/features/memorization/services/memorization_tts_stub.dart';

MemorizationTts createPlatformMemorizationTts() => _IoMemorizationTts();

class _IoMemorizationTts implements MemorizationTts {
  _IoMemorizationTts() : _tts = FlutterTts();

  final FlutterTts _tts;
  var _initialized = false;

  Future<void> _ensureInit() async {
    if (_initialized) return;
    await _tts.setSpeechRate(0.45);
    await _tts.awaitSpeakCompletion(true);
    _initialized = true;
  }

  @override
  Future<void> speak(String text, {String? cacheKey}) async {
    await _ensureInit();
    await _tts.speak(text);
  }

  @override
  Future<void> stop() async {
    await _tts.stop();
  }
}
