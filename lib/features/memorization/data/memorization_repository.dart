import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:paedia/features/memorization/data/bible_books.dart';
import 'package:paedia/features/memorization/data/known_scripture.dart';
import 'package:paedia/features/memorization/data/memorization_accountability_settings.dart';
import 'package:paedia/features/memorization/data/memorization_firestore_sync.dart';
import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/data/memorization_preferences.dart';
import 'package:paedia/features/memorization/data/memorization_reminder_settings.dart';
import 'package:paedia/features/memorization/data/memorization_voice_settings.dart';
import 'package:paedia/features/memorization/domain/mastery_gating.dart';
import 'package:paedia/features/memorization/domain/memory_health.dart';
import 'package:paedia/features/memorization/domain/recitation_grade.dart';
import 'package:paedia/features/memorization/data/passage_work.dart';
import 'package:paedia/features/memorization/domain/scripture_ref.dart';
import 'package:paedia/features/memorization/domain/scripture_reference_parser.dart';
import 'package:paedia/features/memorization/domain/session_composer.dart';
import 'package:paedia/features/memorization/domain/srs_scheduler.dart';
import 'package:paedia/features/memorization/domain/streak_calculator.dart';
import 'package:paedia/features/memorization/services/bible_api_service.dart';

/// Persistence and session orchestration for scripture memorization.
class MemorizationRepository {
  MemorizationRepository({
    SharedPreferences? prefs,
    MemorizationPassage? passage,
    BibleApiService? bibleApi,
  })  : _prefs = prefs,
        _passage = passage,
        _injectedPassage = passage != null,
        _bibleApi = bibleApi ?? BibleApiService();

  SharedPreferences? _prefs;
  MemorizationPassage? _passage;
  final bool _injectedPassage;
  String? _loadedCacheKey;
  final BibleApiService _bibleApi;
  MemorizationFirestoreSync? _firestoreSync;
  final _progressControllers =
      <String, StreamController<UserMemorizationProgress>>{};

  static String _progressKey(String uid) => 'paedia_memorization_progress_$uid';

  Future<SharedPreferences> get _preferences async =>
      _prefs ??= await SharedPreferences.getInstance();

  void _invalidatePassageCache() {
    _passage = null;
    _loadedCacheKey = null;
  }

  String _passageCacheKey(UserMemorizationProgress progress) {
    final custom = progress.customPassageSpec;
    if (progress.selectedPassageId == 'custom' && custom != null) {
      return 'custom_${custom.bookId}_${custom.chapter}_${custom.verseStart}_${custom.verseEnd}';
    }
    return progress.selectedPassageId;
  }

  Future<MemorizationPassage> loadPassage() async {
    if (_passage != null) return _passage!;
    return loadPassageForUser('');
  }

  Future<MemorizationPassage> loadPassageForUser(String uid) async {
    if (_injectedPassage && _passage != null) return _passage!;

    final progress = uid.isEmpty
        ? const UserMemorizationProgress(uid: '')
        : await getProgress(uid);

    if (_passage != null && _loadedCacheKey == _passageCacheKey(progress)) {
      return _passage!;
    }

    if (_passage != null && uid.isEmpty) {
      return _passage!;
    }

    final catalog = await loadPassageCatalog();
    final entry = catalog.firstWhere(
      (e) => e.id == progress.selectedPassageId,
      orElse: () => catalog.first,
    );

    _passage = await _loadPassageEntry(entry, progress);
    _loadedCacheKey = _passageCacheKey(progress);
    return _passage!;
  }

  Future<MemorizationPassage> _loadPassageEntry(
    PassageCatalogEntry entry,
    UserMemorizationProgress progress,
  ) async {
    switch (entry.source) {
      case PassageSourceType.asset:
        return loadMemorizationPassageFromAssets(
          assetPath: entry.assetPath ?? _fixtureAssetPath,
        );
      case PassageSourceType.bibleApi:
        return _bibleApi.fetchPassage(
          passageId: entry.id,
          bookApiName: entry.bookId!,
          bookDisplayName: entry.bookName!,
          chapter: entry.chapter!,
          verseStart: entry.verseStart!,
          verseEnd: entry.verseEnd!,
        );
      case PassageSourceType.custom:
        final spec = progress.customPassageSpec;
        if (spec == null) {
          throw StateError('Custom passage selected but no range configured');
        }
        return _bibleApi.fetchPassage(
          passageId: spec.passageId,
          bookApiName: spec.bookId,
          bookDisplayName: spec.bookName,
          chapter: spec.chapter,
          verseStart: spec.verseStart,
          verseEnd: spec.verseEnd,
        );
    }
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
    return _migratePassageWorks(_decodeProgress(uid, raw));
  }

  Future<void> saveProgress(UserMemorizationProgress progress) async {
    final synced = _syncActivePassageToWorks(progress);
    final prefs = await _preferences;
    await prefs.setString(
      _progressKey(synced.uid),
      jsonEncode(_encodeProgress(synced)),
    );
    if (!_injectedPassage) {
      _invalidatePassageCache();
    }
    final controller = _progressControllers[synced.uid];
    if (controller != null && !controller.isClosed) {
      controller.add(synced);
    }
    if (synced.uid.isNotEmpty) {
      unawaited(_syncToFirestore(synced));
    }
  }

  Future<void> _syncToFirestore(UserMemorizationProgress progress) async {
    try {
      _firestoreSync ??= MemorizationFirestoreSync();
      final passage = await loadPassageForUser(progress.uid);
      final completion = progress.passageCompletionPercent(passage);
      await _firestoreSync!.syncProgress(
        progress: progress,
        passage: passage,
        completionPercent: completion,
      );
    } catch (_) {
      // Firestore sync is best-effort; local cache remains source of truth.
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

    final startVerse = progress.currentVerseReference;
    final candidateNewIds = passage.chunks
        .where(
          (c) =>
              isVerseAtOrAfter(c.verseReference, startVerse) &&
              !introducedIds.contains(c.id),
        )
        .map((c) => c.id)
        .toList();

    final verseCount = newVersesForPace(
        progress.learningPaceVersesPerDay, progress.sessionPreset);
    final selectedNewIds = selectChunkIdsForVerseCount(
      passageChunks: passage.chunks,
      candidateNewChunkIds: candidateNewIds,
      verseCount: verseCount,
    );

    final dueKnown = progress.knownScriptures
        .where((k) => isChunkDueForReview(k.srs, now))
        .map((k) => k.id)
        .toList();

    return composeSession(
      preset: progress.sessionPreset,
      dueReviewChunkIds: dueReviews,
      newChunkIds: selectedNewIds,
      currentVerseReference: progress.currentVerseReference,
      dueKnownScriptureIds: dueKnown,
      now: now,
    );
  }

  Future<UserMemorizationProgress> addKnownScripture({
    required String uid,
    required String reference,
    required String text,
    ReviewCadence cadence = ReviewCadence.weekly,
    int? customIntervalDays,
  }) async {
    final progress = await getProgress(uid);
    final now = DateTime.now();
    final id = 'known_${now.millisecondsSinceEpoch}';
    final entry = KnownScripture(
      id: id,
      reference: reference,
      text: text,
      cadence: cadence,
      customIntervalDays: customIntervalDays,
      addedAt: now,
      srs: initialSrsForCadence(cadence, now, customDays: customIntervalDays),
    );
    final updated = progress.copyWith(
      knownScriptures: [...progress.knownScriptures, entry],
    );
    await saveProgress(updated);
    return updated;
  }

  Future<UserMemorizationProgress> removeKnownScripture({
    required String uid,
    required String knownId,
  }) async {
    final progress = await getProgress(uid);
    final updated = progress.copyWith(
      knownScriptures:
          progress.knownScriptures.where((k) => k.id != knownId).toList(),
    );
    await saveProgress(updated);
    return updated;
  }

  Future<void> recordKnownScriptureRating({
    required String uid,
    required String knownId,
    required SrsRating rating,
  }) async {
    final progress = await getProgress(uid);
    final now = DateTime.now();
    final list = progress.knownScriptures.map((k) {
      if (k.id != knownId) return k;
      return k.copyWith(srs: applySrsRating(k.srs, rating, now));
    }).toList();
    await saveProgress(progress.copyWith(knownScriptures: list));
  }

  KnownScripture? knownScriptureById(
    UserMemorizationProgress progress,
    String id,
  ) {
    for (final k in progress.knownScriptures) {
      if (k.id == id) return k;
    }
    return null;
  }

  MemorizationChunk chunkFromKnownScripture(KnownScripture known) {
    return MemorizationChunk(
      id: 'known:${known.id}',
      passageId: 'known',
      chapter: 0,
      sectionId: 'known',
      verseReference: known.reference,
      chunkIndexInVerse: 0,
      chunkIndexInPassage: 0,
      text: known.text,
      audioText: known.text,
      wordCount: known.text.split(RegExp(r'\s+')).length,
      tags: const ['known'],
    );
  }

  /// Marks all chunks through [throughVerseReference] as already memorized.
  Future<UserMemorizationProgress> markMemorizedThroughVerse({
    required String uid,
    required MemorizationPassage passage,
    required String throughVerseReference,
    bool advanceStartToNext = true,
  }) async {
    final progress = await getProgress(uid);
    final now = DateTime.now();
    final chunkMap = Map<String, ChunkProgress>.from(progress.chunkProgress);

    for (final chunk in passage.chunks) {
      if (!isVerseAtOrBefore(chunk.verseReference, throughVerseReference)) {
        continue;
      }
      chunkMap[chunk.id] = ChunkProgress(
        chunkId: chunk.id,
        masteryLevel: 5,
        introducedDate: now,
        srs: const SrsState(intervalDays: 30, reviewCount: 5),
      );
    }

    var nextStart = progress.currentVerseReference;
    if (advanceStartToNext) {
      final verses = orderedVerseReferencesFromChunks(passage.chunks);
      final throughIndex =
          indexOfVerseReference(verses, throughVerseReference);
      if (throughIndex >= 0 && throughIndex + 1 < verses.length) {
        nextStart = verses[throughIndex + 1];
      } else {
        nextStart = throughVerseReference;
      }
    }

    final updated = progress.copyWith(
      chunkProgress: chunkMap,
      currentVerseReference: nextStart,
    );
    await saveProgress(updated);
    return updated;
  }

  Future<UserMemorizationProgress> createPassageWork({
    required String uid,
    required String title,
    required String selectedPassageId,
    CustomPassageSpec? customPassageSpec,
    required String startVerseReference,
  }) async {
    final progress = _syncActivePassageToWorks(await getProgress(uid));
    final now = DateTime.now();
    final workId = 'work_${now.millisecondsSinceEpoch}';
    final newWork = PassageWork(
      id: workId,
      title: title,
      selectedPassageId: selectedPassageId,
      customPassageSpec: customPassageSpec,
      currentVerseReference: startVerseReference,
      createdAt: now,
      lastOpenedAt: now,
    );
    final updated = progress.copyWith(
      passageWorks: [...progress.passageWorks, newWork],
      activePassageWorkId: workId,
      selectedPassageId: selectedPassageId,
      customPassageSpec: customPassageSpec,
      currentVerseReference: startVerseReference,
      chunkProgress: {},
    );
    await saveProgress(updated);
    return updated;
  }

  Future<UserMemorizationProgress> switchPassageWork(
    String uid,
    String workId,
  ) async {
    final progress = _syncActivePassageToWorks(await getProgress(uid));
    final work = progress.passageWorks.firstWhere((w) => w.id == workId);
    final updated = progress.copyWith(
      activePassageWorkId: workId,
      selectedPassageId: work.selectedPassageId,
      customPassageSpec: work.customPassageSpec,
      currentVerseReference: work.currentVerseReference,
      chunkProgress: work.chunkProgress,
    );
    await saveProgress(updated);
    return updated;
  }

  Future<UserMemorizationProgress> removePassageWork(
    String uid,
    String workId,
  ) async {
    final progress = _syncActivePassageToWorks(await getProgress(uid));
    final remaining =
        progress.passageWorks.where((w) => w.id != workId).toList();
    if (remaining.isEmpty) {
      throw StateError('Cannot remove the last passage');
    }
    final nextActive = progress.activePassageWorkId == workId
        ? remaining.last.id
        : progress.activePassageWorkId!;
    final switched = remaining.firstWhere((w) => w.id == nextActive);
    final updated = progress.copyWith(
      passageWorks: remaining,
      activePassageWorkId: nextActive,
      selectedPassageId: switched.selectedPassageId,
      customPassageSpec: switched.customPassageSpec,
      currentVerseReference: switched.currentVerseReference,
      chunkProgress: switched.chunkProgress,
    );
    await saveProgress(updated);
    return updated;
  }

  UserMemorizationProgress _migratePassageWorks(
    UserMemorizationProgress progress,
  ) {
    if (progress.passageWorks.isNotEmpty) {
      final active = progress.activePassageWork;
      if (active == null) return progress;
      return progress.copyWith(
        selectedPassageId: active.selectedPassageId,
        customPassageSpec: active.customPassageSpec,
        currentVerseReference: active.currentVerseReference,
        chunkProgress: active.chunkProgress,
      );
    }
    final now = DateTime.now();
    final workId = 'work_${now.millisecondsSinceEpoch}';
    final title = progress.customPassageSpec != null
        ? '${progress.customPassageSpec!.bookName} '
            '${progress.customPassageSpec!.chapter}:'
            '${progress.customPassageSpec!.verseStart}–'
            '${progress.customPassageSpec!.verseEnd}'
        : progress.selectedPassageId;
    final work = PassageWork(
      id: workId,
      title: title,
      selectedPassageId: progress.selectedPassageId,
      customPassageSpec: progress.customPassageSpec,
      currentVerseReference: progress.currentVerseReference,
      chunkProgress: progress.chunkProgress,
      createdAt: now,
      lastOpenedAt: now,
    );
    return progress.copyWith(
      passageWorks: [work],
      activePassageWorkId: workId,
    );
  }

  UserMemorizationProgress _syncActivePassageToWorks(
    UserMemorizationProgress progress,
  ) {
    final migrated = _migratePassageWorks(progress);
    if (migrated.passageWorks.isEmpty) return migrated;
    final activeId =
        migrated.activePassageWorkId ?? migrated.passageWorks.first.id;
    final works = migrated.passageWorks.map((work) {
      if (work.id != activeId) return work;
      return work.copyWith(
        selectedPassageId: migrated.selectedPassageId,
        customPassageSpec: migrated.customPassageSpec,
        currentVerseReference: migrated.currentVerseReference,
        chunkProgress: migrated.chunkProgress,
        lastOpenedAt: DateTime.now(),
      );
    }).toList();
    return migrated.copyWith(passageWorks: works);
  }

  Future<UserMemorizationProgress> setStartVerse({
    required String uid,
    required String verseReference,
  }) async {
    final progress = await getProgress(uid);
    final updated = progress.copyWith(currentVerseReference: verseReference);
    await saveProgress(updated);
    return updated;
  }

  Future<UserMemorizationProgress> completeSession({
    required String uid,
    required Duration duration,
    required List<String> practicedChunkIds,
  }) async {
    final progress = await getProgress(uid);
    final passage = await loadPassageForUser(uid);
    final now = DateTime.now();
    var updated = progress.copyWith(
      streak: updateStreak(
        progress.streak,
        now,
        duration,
        streakEnabled: progress.preferences.streakEnabled,
      ),
    );

    final chunkMap = Map<String, ChunkProgress>.from(progress.chunkProgress);
    for (final chunkId in practicedChunkIds) {
      if (passage.chunkById(chunkId) == null) continue;
      final existing = chunkMap[chunkId] ?? ChunkProgress(chunkId: chunkId);
      chunkMap[chunkId] = existing.copyWith(
        masteryLevel: masteryAfterSuccess(existing.masteryLevel),
        introducedDate: existing.introducedDate ?? now,
      );
    }

    final passageChunkIds = practicedChunkIds
        .where((id) => passage.chunkById(id) != null)
        .toList();
    final lastId = passageChunkIds.isEmpty ? null : passageChunkIds.last;
    final lastChunk = lastId != null ? passage.chunkById(lastId) : null;
    if (lastChunk != null) {
      final verses = orderedVerseReferencesFromChunks(passage.chunks);
      final idx = indexOfVerseReference(verses, lastChunk.verseReference);
      if (idx >= 0 && idx + 1 < verses.length) {
        updated = updated.copyWith(currentVerseReference: verses[idx + 1]);
      }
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
      'customPassageSpec': progress.customPassageSpec?.toJson(),
      'learningPaceVersesPerDay': progress.learningPaceVersesPerDay,
      'sessionPreset': progress.sessionPreset.name,
      'gradingMode': progress.gradingMode.name,
      'reminderSettings': progress.reminderSettings.toJson(),
      'voiceSettings': progress.voiceSettings.toJson(),
      'preferences': progress.preferences.toJson(),
      'knownScriptures':
          progress.knownScriptures.map((k) => k.toJson()).toList(),
      'accountabilitySettings': progress.accountabilitySettings.toJson(),
      'onboardingComplete': progress.onboardingComplete,
      'activePassageWorkId': progress.activePassageWorkId,
      'passageWorks': progress.passageWorks.map((w) => w.toJson()).toList(),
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
    final customJson = json['customPassageSpec'] as Map<String, dynamic>?;
    final prefsJson = json['preferences'] as Map<String, dynamic>?;
    final knownJson = json['knownScriptures'] as List<dynamic>? ?? [];
    final accountabilityJson =
        json['accountabilitySettings'] as Map<String, dynamic>?;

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

    final worksJson = json['passageWorks'] as List<dynamic>? ?? [];

    return UserMemorizationProgress(
      uid: uid,
      selectedPassageId: json['selectedPassageId'] as String? ?? 'matthew-5',
      currentVerseReference:
          json['currentVerseReference'] as String? ?? 'Matthew 5:1',
      customPassageSpec:
          customJson != null ? CustomPassageSpec.fromJson(customJson) : null,
      learningPaceVersesPerDay: json['learningPaceVersesPerDay'] as int? ?? 1,
      sessionPreset: SessionPreset.values.byName(
        json['sessionPreset'] as String? ?? SessionPreset.standard.name,
      ),
      gradingMode: GradingMode.values.byName(
        json['gradingMode'] as String? ?? GradingMode.hybrid.name,
      ),
      reminderSettings: json['reminderSettings'] != null
          ? MemorizationReminderSettings.fromJson(
              json['reminderSettings'] as Map<String, dynamic>,
            )
          : const MemorizationReminderSettings(),
      voiceSettings: json['voiceSettings'] != null
          ? MemorizationVoiceSettings.fromJson(
              json['voiceSettings'] as Map<String, dynamic>,
            )
          : const MemorizationVoiceSettings(),
      preferences: prefsJson != null
          ? MemorizationPreferences.fromJson(prefsJson)
          : const MemorizationPreferences(),
      knownScriptures: knownJson
          .map((e) => KnownScripture.fromJson(e as Map<String, dynamic>))
          .toList(),
      accountabilitySettings: accountabilityJson != null
          ? MemorizationAccountabilitySettings.fromJson(accountabilityJson)
          : const MemorizationAccountabilitySettings(),
      onboardingComplete: json['onboardingComplete'] as bool? ?? false,
      activePassageWorkId: json['activePassageWorkId'] as String?,
      passageWorks: worksJson
          .map((e) => PassageWork.fromJson(e as Map<String, dynamic>))
          .toList(),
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

const _fixtureAssetPath = 'assets/jsons/sotm_chunks_fixture.json';
