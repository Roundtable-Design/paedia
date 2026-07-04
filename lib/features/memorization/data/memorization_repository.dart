import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/domain/mastery_gating.dart';
import 'package:paedia/features/memorization/domain/memory_health.dart';
import 'package:paedia/features/memorization/domain/recitation_grade.dart';
import 'package:paedia/features/memorization/domain/session_composer.dart';
import 'package:paedia/features/memorization/domain/srs_scheduler.dart';
import 'package:paedia/features/memorization/domain/streak_calculator.dart';

/// Persistence and session orchestration for scripture memorization.
class MemorizationRepository {
  MemorizationRepository({
    SharedPreferences? prefs,
    MemorizationPassage? passage,
  })  : _prefs = prefs,
        _passage = passage;

  SharedPreferences? _prefs;
  MemorizationPassage? _passage;
  String? _loadedPassageId;
  final _progressControllers =
      <String, StreamController<UserMemorizationProgress>>{};

  static String _progressKey(String uid) => 'paedia_memorization_progress_$uid';

  Future<SharedPreferences> get _preferences async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<MemorizationPassage> loadPassage() async {
    if (_passage != null) return _passage!;
    return loadPassageForUser('');
  }

  Future<MemorizationPassage> loadPassageForUser(String uid) async {
    final progress = uid.isEmpty
        ? const UserMemorizationProgress(uid: '')
        : await getProgress(uid);
    if (_passage != null &&
        (_loadedPassageId == null ||
            _loadedPassageId == progress.selectedPassageId)) {
      _loadedPassageId ??= progress.selectedPassageId;
      return _passage!;
    }
    final catalog = await loadPassageCatalog();
    final entry = catalog.firstWhere(
      (e) => e.id == progress.selectedPassageId,
      orElse: () => catalog.first,
    );
    _loadedPassageId = progress.selectedPassageId;
    _passage = await loadMemorizationPassageFromAssets(
      assetPath: entry.assetPath,
    );
    return _passage!;
  }

  Stream<UserMemorizationProgress> watchProgress(String uid) {
    final controller = _progressControllers.putIfAbsent(
      uid,
      () => StreamController<UserMemorizationProgress>.broadcast(),
    );
    unawaited(_emitProgress(uid, controller));
    return controller.stream;
  }

  Future<UserMemorizationProgress> getProgress(String uid) async {
    final prefs = await _preferences;
    final raw = prefs.getString(_progressKey(uid));
    if (raw == null) {
      return UserMemorizationProgress(uid: uid);
    }
    return _decodeProgress(uid, raw);
  }

  Future<void> saveProgress(UserMemorizationProgress progress) async {
    final prefs = await _preferences;
    await prefs.setString(
      _progressKey(progress.uid),
      jsonEncode(_encodeProgress(progress)),
    );
    final controller = _progressControllers[progress.uid];
    if (controller != null && !controller.isClosed) {
      controller.add(progress);
    }
  }

  Future<ComposedSession> composeTodaySession(String uid) async {
    final passage = await loadPassageForUser(uid);
    final progress = await getProgress(uid);
    final now = DateTime.now();

    final srsMap = {
      for (final entry in progress.chunkProgress.entries)
        entry.key: entry.value.srs,
    };
    final dueReviews = sortDueReviews(srsMap, now);

    final introducedIds = progress.chunkProgress.entries
        .where((e) => e.value.introducedDate != null)
        .map((e) => e.key)
        .toSet();
    final newChunkIds = passage.chunks
        .map((c) => c.id)
        .where((id) => !introducedIds.contains(id))
        .toList();

    return composeSession(
      preset: progress.sessionPreset,
      dueReviewChunkIds: dueReviews,
      newChunkIds: newChunkIds,
      currentVerseReference: progress.currentVerseReference,
      learningPaceVersesPerDay: progress.learningPaceVersesPerDay,
      now: now,
    );
  }

  Future<UserMemorizationProgress> completeSession({
    required String uid,
    required Duration duration,
    required List<String> practicedChunkIds,
  }) async {
    final progress = await getProgress(uid);
    final now = DateTime.now();
    var updated = progress.copyWith(
      streak: updateStreak(progress.streak, now, duration),
    );

    final chunkMap = Map<String, ChunkProgress>.from(progress.chunkProgress);
    for (final chunkId in practicedChunkIds) {
      final existing = chunkMap[chunkId] ?? ChunkProgress(chunkId: chunkId);
      chunkMap[chunkId] = existing.copyWith(
        masteryLevel: masteryAfterSuccess(existing.masteryLevel),
        introducedDate: existing.introducedDate ?? now,
      );
    }
    updated = updated.copyWith(chunkProgress: chunkMap);
    await saveProgress(updated);
    return updated;
  }

  Future<void> recordSrsRating({
    required String uid,
    required String chunkId,
    required SrsRating rating,
  }) async {
    final progress = await getProgress(uid);
    final existing =
        progress.chunkProgress[chunkId] ?? ChunkProgress(chunkId: chunkId);
    final srs = applySrsRating(existing.srs, rating, DateTime.now());
    final mastery = rating == SrsRating.again
        ? masteryAfterAgain(existing.masteryLevel)
        : existing.masteryLevel;

    final chunkMap = Map<String, ChunkProgress>.from(progress.chunkProgress);
    chunkMap[chunkId] = existing.copyWith(masteryLevel: mastery, srs: srs);
    await saveProgress(progress.copyWith(chunkProgress: chunkMap));
  }

  Future<void> setOnboardingComplete(String uid) async {
    final progress = await getProgress(uid);
    await saveProgress(progress.copyWith(onboardingComplete: true));
  }

  Future<double> memoryHealth(String uid) async {
    final progress = await getProgress(uid);
    final snapshots = progress.chunkProgress.values
        .map(
          (c) => ChunkProgressSnapshot(
            masteryLevel: c.masteryLevel,
            srsIntervalDays: c.srs.intervalDays,
          ),
        )
        .toList();
    return memoryHealthScore(snapshots);
  }

  Future<void> _emitProgress(
    String uid,
    StreamController<UserMemorizationProgress> controller,
  ) async {
    controller.add(await getProgress(uid));
  }

  Map<String, dynamic> _encodeProgress(UserMemorizationProgress progress) {
    return {
      'selectedPassageId': progress.selectedPassageId,
      'currentVerseReference': progress.currentVerseReference,
      'learningPaceVersesPerDay': progress.learningPaceVersesPerDay,
      'sessionPreset': progress.sessionPreset.name,
      'gradingMode': progress.gradingMode.name,
      'onboardingComplete': progress.onboardingComplete,
      'streak': {
        'current': progress.streak.current,
        'longest': progress.streak.longest,
        'lastSessionDate': progress.streak.lastSessionDate?.toIso8601String(),
        'freezesRemaining': progress.streak.freezesRemaining,
      },
      'chunkProgress': progress.chunkProgress.map(
        (key, value) => MapEntry(key, {
          'masteryLevel': value.masteryLevel,
          'introducedDate': value.introducedDate?.toIso8601String(),
          'srs': {
            'intervalDays': value.srs.intervalDays,
            'easeFactor': value.srs.easeFactor,
            'reviewCount': value.srs.reviewCount,
            'nextReviewDate': value.srs.nextReviewDate?.toIso8601String(),
            'lastRating': value.srs.lastRating?.name,
          },
        }),
      ),
    };
  }

  UserMemorizationProgress _decodeProgress(String uid, String raw) {
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final streakJson = json['streak'] as Map<String, dynamic>? ?? {};
    final chunkJson = json['chunkProgress'] as Map<String, dynamic>? ?? {};

    final chunkProgress = <String, ChunkProgress>{};
    for (final entry in chunkJson.entries) {
      final data = entry.value as Map<String, dynamic>;
      final srsJson = data['srs'] as Map<String, dynamic>? ?? {};
      chunkProgress[entry.key] = ChunkProgress(
        chunkId: entry.key,
        masteryLevel: data['masteryLevel'] as int? ?? 0,
        introducedDate: data['introducedDate'] != null
            ? DateTime.parse(data['introducedDate'] as String)
            : null,
        srs: SrsState(
          intervalDays: (srsJson['intervalDays'] as num?)?.toDouble() ?? 0,
          easeFactor: (srsJson['easeFactor'] as num?)?.toDouble() ?? 2.5,
          reviewCount: srsJson['reviewCount'] as int? ?? 0,
          nextReviewDate: srsJson['nextReviewDate'] != null
              ? DateTime.parse(srsJson['nextReviewDate'] as String)
              : null,
          lastRating: srsJson['lastRating'] != null
              ? SrsRating.values.byName(srsJson['lastRating'] as String)
              : null,
        ),
      );
    }

    return UserMemorizationProgress(
      uid: uid,
      selectedPassageId:
          json['selectedPassageId'] as String? ?? 'sermon-on-the-mount',
      currentVerseReference:
          json['currentVerseReference'] as String? ?? 'Matthew 5:1',
      learningPaceVersesPerDay: json['learningPaceVersesPerDay'] as int? ?? 1,
      sessionPreset: SessionPreset.values.byName(
        json['sessionPreset'] as String? ?? SessionPreset.standard.name,
      ),
      gradingMode: GradingMode.values.byName(
        json['gradingMode'] as String? ?? GradingMode.hybrid.name,
      ),
      onboardingComplete: json['onboardingComplete'] as bool? ?? false,
      streak: StreakState(
        current: streakJson['current'] as int? ?? 0,
        longest: streakJson['longest'] as int? ?? 0,
        lastSessionDate: streakJson['lastSessionDate'] != null
            ? DateTime.parse(streakJson['lastSessionDate'] as String)
            : null,
        freezesRemaining: streakJson['freezesRemaining'] as int? ?? 1,
      ),
      chunkProgress: chunkProgress,
    );
  }
}
