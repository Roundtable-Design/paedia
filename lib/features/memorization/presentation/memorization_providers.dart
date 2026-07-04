import 'package:flutter_riverpod/flutter_riverpod.dart';

import '/auth/firebase_auth/auth_util.dart';
import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/data/memorization_repository.dart';
import 'package:paedia/features/memorization/domain/session_composer.dart';

final memorizationRepositoryProvider = Provider<MemorizationRepository>((ref) {
  return MemorizationRepository();
});

final memorizationPassageProvider = FutureProvider<MemorizationPassage>((ref) {
  return ref.watch(memorizationRepositoryProvider).loadPassage();
});

final memorizationProgressProvider =
    StreamProvider<UserMemorizationProgress>((ref) {
  final uid = currentUserUid;
  if (uid.isEmpty) {
    return Stream.value(UserMemorizationProgress(uid: ''));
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
