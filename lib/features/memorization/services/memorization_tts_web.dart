import 'dart:async';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;

import 'package:paedia/features/memorization/services/memorization_tts.dart';
import 'package:paedia/features/memorization/services/memorization_tts_stub.dart';

MemorizationTts createPlatformMemorizationTts() => _WebMemorizationTts();

class _WebMemorizationTts implements MemorizationTts {
  @override
  Future<void> speak(String text, {String? cacheKey}) async {
    final synth = html.window.speechSynthesis;
    if (synth == null) return;

    synth.cancel();
    final utterance = html.SpeechSynthesisUtterance(text);
    utterance.rate = 0.92;
    utterance.pitch = 1;
    utterance.volume = 1;

    final completer = Completer<void>();
    utterance.onEnd.listen((_) {
      if (!completer.isCompleted) completer.complete();
    });
    utterance.onError.listen((_) {
      if (!completer.isCompleted) completer.complete();
    });

    synth.speak(utterance);
    await completer.future.timeout(
      const Duration(seconds: 90),
      onTimeout: () {},
    );
  }

  @override
  Future<void> stop() async {
    html.window.speechSynthesis?.cancel();
  }
}
