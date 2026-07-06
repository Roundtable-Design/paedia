import 'dart:convert';

import 'package:flutter/services.dart';

import 'package:paedia/features/memorization/data/bible_books.dart';
import 'package:paedia/features/memorization/data/known_scripture.dart';
import 'package:paedia/features/memorization/data/memorization_accountability_settings.dart';
import 'package:paedia/features/memorization/data/memorization_preferences.dart';
import 'package:paedia/features/memorization/data/memorization_reminder_settings.dart';
import 'package:paedia/features/memorization/data/memorization_voice_settings.dart';
import 'package:paedia/features/memorization/data/passage_work.dart';
import 'package:paedia/features/memorization/domain/recitation_grade.dart';
import 'package:paedia/features/memorization/domain/session_composer.dart';
import 'package:paedia/features/memorization/domain/srs_scheduler.dart';
import 'package:paedia/features/memorization/domain/streak_calculator.dart';

/// A phrase-level learning unit within a passage.
class MemorizationChunk {
  const MemorizationChunk({
    required this.id,
    required this.passageId,
    required this.chapter,
    required this.sectionId,
    required this.verseReference,
    required this.chunkIndexInVerse,
    required this.chunkIndexInPassage,
    required this.text,
    required this.audioText,
    required this.wordCount,
    required this.tags,
  });

  factory MemorizationChunk.fromJson(Map<String, dynamic> json) {
    return MemorizationChunk(
      id: json['id'] as String,
      passageId: json['passageId'] as String,
      chapter: json['chapter'] as int,
      sectionId: json['sectionId'] as String,
      verseReference: json['verseReference'] as String,
      chunkIndexInVerse: json['chunkIndexInVerse'] as int,
      chunkIndexInPassage: json['chunkIndexInPassage'] as int,
      text: json['text'] as String,
      audioText: json['audioText'] as String,
      wordCount: json['wordCount'] as int,
      tags: (json['tags'] as List<dynamic>).cast<String>(),
    );
  }

  final String id;
  final String passageId;
  final int chapter;
  final String sectionId;
  final String verseReference;
  final int chunkIndexInVerse;
  final int chunkIndexInPassage;
  final String text;
  final String audioText;
  final int wordCount;
  final List<String> tags;
}

/// Top-level passage metadata and chunks.
class MemorizationPassage {
  const MemorizationPassage({
    required this.passageId,
    required this.title,
    required this.translation,
    required this.copyright,
    required this.chunks,
  });

  factory MemorizationPassage.fromJson(Map<String, dynamic> json) {
    final chunksJson = json['chunks'] as List<dynamic>;
    return MemorizationPassage(
      passageId: json['passageId'] as String,
      title: json['title'] as String,
      translation: json['translation'] as String,
      copyright: json['copyright'] as String,
      chunks: chunksJson
          .map((c) => MemorizationChunk.fromJson(c as Map<String, dynamic>))
          .toList(),
    );
  }

  final String passageId;
  final String title;
  final String translation;
  final String copyright;
  final List<MemorizationChunk> chunks;

  MemorizationChunk? chunkById(String id) {
    for (final chunk in chunks) {
      if (chunk.id == id) return chunk;
    }
    return null;
  }
}

/// Per-chunk user progress.
class ChunkProgress {
  const ChunkProgress({
    required this.chunkId,
    this.masteryLevel = 0,
    this.srs = const SrsState(),
    this.introducedDate,
  });

  final String chunkId;
  final int masteryLevel;
  final SrsState srs;
  final DateTime? introducedDate;

  ChunkProgress copyWith({
    int? masteryLevel,
    SrsState? srs,
    DateTime? introducedDate,
  }) {
    return ChunkProgress(
      chunkId: chunkId,
      masteryLevel: masteryLevel ?? this.masteryLevel,
      srs: srs ?? this.srs,
      introducedDate: introducedDate ?? this.introducedDate,
    );
  }
}

/// How a catalog passage is loaded.
enum PassageSourceType { asset, bibleApi, custom }

/// Catalog entry for a memorizable passage.
class PassageCatalogEntry {
  const PassageCatalogEntry({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.source,
    this.assetPath,
    this.bookId,
    this.bookName,
    this.chapter,
    this.verseStart,
    this.verseEnd,
    this.available = true,
  });

  factory PassageCatalogEntry.fromJson(Map<String, dynamic> json) {
    final sourceName = json['source'] as String? ?? 'asset';
    return PassageCatalogEntry(
      id: json['id'] as String,
      title: json['title'] as String,
      subtitle: json['subtitle'] as String? ?? '',
      source: PassageSourceType.values.byName(sourceName),
      assetPath: json['assetPath'] as String?,
      bookId: json['bookId'] as String?,
      bookName: json['bookName'] as String?,
      chapter: json['chapter'] as int?,
      verseStart: json['verseStart'] as int?,
      verseEnd: json['verseEnd'] as int?,
      available: json['available'] as bool? ?? true,
    );
  }

  final String id;
  final String title;
  final String subtitle;
  final PassageSourceType source;
  final String? assetPath;
  final String? bookId;
  final String? bookName;
  final int? chapter;
  final int? verseStart;
  final int? verseEnd;
  final bool available;
}

/// Aggregate user progress for a passage.
class UserMemorizationProgress {
  const UserMemorizationProgress({
    required this.uid,
    this.selectedPassageId = 'matthew-5',
    this.currentVerseReference = 'Matthew 5:1',
    this.customPassageSpec,
    this.learningPaceVersesPerDay = 1,
    this.streak = const StreakState(),
    this.chunkProgress = const {},
    this.sessionPreset = SessionPreset.standard,
    this.gradingMode = GradingMode.hybrid,
    this.reminderSettings = const MemorizationReminderSettings(),
    this.voiceSettings = const MemorizationVoiceSettings(),
    this.preferences = const MemorizationPreferences(),
    this.knownScriptures = const [],
    this.accountabilitySettings = const MemorizationAccountabilitySettings(),
    this.onboardingComplete = false,
    this.passageWorks = const [],
    this.activePassageWorkId,
  });

  final String uid;
  final String selectedPassageId;
  final String currentVerseReference;
  final CustomPassageSpec? customPassageSpec;
  final int learningPaceVersesPerDay;
  final StreakState streak;
  final Map<String, ChunkProgress> chunkProgress;
  final SessionPreset sessionPreset;
  final GradingMode gradingMode;
  final MemorizationReminderSettings reminderSettings;
  final MemorizationVoiceSettings voiceSettings;
  final MemorizationPreferences preferences;
  final List<KnownScripture> knownScriptures;
  final MemorizationAccountabilitySettings accountabilitySettings;
  final bool onboardingComplete;
  final List<PassageWork> passageWorks;
  final String? activePassageWorkId;

  PassageWork? get activePassageWork {
    if (passageWorks.isEmpty) return null;
    final id = activePassageWorkId ?? passageWorks.first.id;
    for (final work in passageWorks) {
      if (work.id == id) return work;
    }
    return passageWorks.first;
  }

  UserMemorizationProgress copyWith({
    String? selectedPassageId,
    String? currentVerseReference,
    CustomPassageSpec? customPassageSpec,
    int? learningPaceVersesPerDay,
    StreakState? streak,
    Map<String, ChunkProgress>? chunkProgress,
    SessionPreset? sessionPreset,
    GradingMode? gradingMode,
    MemorizationReminderSettings? reminderSettings,
    MemorizationVoiceSettings? voiceSettings,
    MemorizationPreferences? preferences,
    List<KnownScripture>? knownScriptures,
    MemorizationAccountabilitySettings? accountabilitySettings,
    bool? onboardingComplete,
    List<PassageWork>? passageWorks,
    String? activePassageWorkId,
  }) {
    return UserMemorizationProgress(
      uid: uid,
      selectedPassageId: selectedPassageId ?? this.selectedPassageId,
      currentVerseReference:
          currentVerseReference ?? this.currentVerseReference,
      customPassageSpec: customPassageSpec ?? this.customPassageSpec,
      learningPaceVersesPerDay:
          learningPaceVersesPerDay ?? this.learningPaceVersesPerDay,
      streak: streak ?? this.streak,
      chunkProgress: chunkProgress ?? this.chunkProgress,
      sessionPreset: sessionPreset ?? this.sessionPreset,
      gradingMode: gradingMode ?? this.gradingMode,
      reminderSettings: reminderSettings ?? this.reminderSettings,
      voiceSettings: voiceSettings ?? this.voiceSettings,
      preferences: preferences ?? this.preferences,
      knownScriptures: knownScriptures ?? this.knownScriptures,
      accountabilitySettings:
          accountabilitySettings ?? this.accountabilitySettings,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      passageWorks: passageWorks ?? this.passageWorks,
      activePassageWorkId: activePassageWorkId ?? this.activePassageWorkId,
    );
  }

  double passageCompletionPercent(MemorizationPassage passage) {
    if (passage.chunks.isEmpty) return 0;
    final introduced =
        chunkProgress.values.where((p) => p.introducedDate != null).length;
    return (introduced / passage.chunks.length) * 100;
  }
}

const _fixtureAssetPath = 'assets/jsons/sotm_chunks_fixture.json';
const _catalogAssetPath = 'assets/jsons/passages_catalog.json';

Future<List<PassageCatalogEntry>> loadPassageCatalog() async {
  final raw = await rootBundle.loadString(_catalogAssetPath);
  final json = jsonDecode(raw) as Map<String, dynamic>;
  final list = json['passages'] as List<dynamic>;
  return list
      .map((e) => PassageCatalogEntry.fromJson(e as Map<String, dynamic>))
      .toList();
}

Future<MemorizationPassage> loadMemorizationPassageFromAssets({
  String assetPath = _fixtureAssetPath,
}) async {
  final raw = await rootBundle.loadString(assetPath);
  return MemorizationPassage.fromJson(
    jsonDecode(raw) as Map<String, dynamic>,
  );
}

MemorizationPassage memorizationPassageFromJsonString(String raw) {
  return MemorizationPassage.fromJson(
    jsonDecode(raw) as Map<String, dynamic>,
  );
}
