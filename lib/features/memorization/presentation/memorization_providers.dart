import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/auth/firebase_auth/auth_util.dart';
import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/data/memorization_repository.dart';
import 'package:paedia/features/memorization/domain/session_composer.dart';
import 'package:paedia/features/memorization/data/memorization_voice_settings.dart';
import 'package:paedia/features/memorization/services/ai_memorization_tts.dart';
import 'package:paedia/features/memorization/services/memorization_audio_service.dart';
import 'package:paedia/features/memorization/services/memorization_tts.dart';
import 'package:paedia/features/memorization/services/memorization_tts_platform.dart';
import 'package:paedia/features/memorization/services/recitation_grading_service.dart';
import 'package:paedia/features/memorization/services/speech_recognition_service.dart';

final memorizationRepositoryProvider = Provider<MemorizationRepository>((ref) {
  return MemorizationRepository();
});

final memorizationPassageProvider = FutureProvider<MemorizationPassage>((ref) {
  final uid = currentUserUid;
  return ref.watch(memorizationRepositoryProvider).loadPassageForUser(uid);
});

final memorizationProgressProvider =
    StreamProvider<UserMemorizationProgress>((ref) {
  final uid = currentUserUid;
  if (uid.isEmpty) {
    return Stream.value(const UserMemorizationProgress(uid: ''));
  }
  return ref.watch(memorizationRepositoryProvider).watchProgress(uid);
});

final todayMemorizationSessionProvider =
    FutureProvider<ComposedSession>((ref) async {
  final uid = currentUserUid;
  if (uid.isEmpty) {
    return const ComposedSession(
      chunks: [],
      includesCumulativeChain: false,
      estimatedMinutes: 0,
      currentVerseReference: 'Matthew 5:1',
    );
  }
  return ref.watch(memorizationRepositoryProvider).composeTodaySession(uid);
});

final memorizationHealthProvider = FutureProvider<double>((ref) async {
  final uid = currentUserUid;
  if (uid.isEmpty) return 0;
  return ref.watch(memorizationRepositoryProvider).memoryHealth(uid);
});

final memorizationAudioServiceProvider =
    Provider<MemorizationAudioService>((ref) {
  return MemorizationAudioService();
});

final memorizationTtsProvider = Provider<MemorizationTts>((ref) {
  final progress = ref.watch(memorizationProgressProvider).value;
  final settings = progress?.voiceSettings ?? const MemorizationVoiceSettings();

  if (settings.mode == MemorizationAudioMode.device) {
    return createMemorizationTts();
  }

  final tts = AiMemorizationTts(
    audioService: ref.watch(memorizationAudioServiceProvider),
    voiceSettings: settings,
  );
  ref.onDispose(tts.dispose);
  return tts;
});

final recitationGradingServiceProvider =
    Provider<RecitationGradingService>((ref) {
  return RecitationGradingService();
});

final speechRecognitionServiceProvider =
    Provider<SpeechRecognitionService>((ref) {
  return SpeechRecognitionService();
});
