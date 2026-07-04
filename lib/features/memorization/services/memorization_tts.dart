import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;

import 'package:paedia/features/memorization/data/memorization_models.dart';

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
    if (!kIsWeb) {
      await _tts.awaitSpeakCompletion(true);
    }
    _initialized = true;
  }

  @override
  Future<void> speak(String text) async {
    await _ensureInit();
    if (kIsWeb) {
      await _speakWebWithCompletion(text);
      return;
    }
    await _tts.speak(text);
  }

  Future<void> _speakWebWithCompletion(String text) async {
    final completer = Completer<void>();
    _tts.setCompletionHandler(() {
      if (!completer.isCompleted) completer.complete();
    });
    _tts.setErrorHandler((msg) {
      if (!completer.isCompleted) completer.complete();
    });
    await _tts.speak(text);
    await completer.future.timeout(
      const Duration(seconds: 60),
      onTimeout: () {},
    );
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
