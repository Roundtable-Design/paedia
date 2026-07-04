import 'dart:convert';

import 'package:flutter/services.dart';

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

/// Aggregate user progress for a passage.
class UserMemorizationProgress {
  const UserMemorizationProgress({
    required this.uid,
    this.currentVerseReference = 'Matthew 5:1',
    this.learningPaceVersesPerDay = 1,
    this.streak = const StreakState(),
    this.chunkProgress = const {},
    this.sessionPreset = SessionPreset.standard,
    this.onboardingComplete = false,
  });

  final String uid;
  final String currentVerseReference;
  final int learningPaceVersesPerDay;
  final StreakState streak;
  final Map<String, ChunkProgress> chunkProgress;
  final SessionPreset sessionPreset;
  final bool onboardingComplete;

  UserMemorizationProgress copyWith({
    String? currentVerseReference,
    int? learningPaceVersesPerDay,
    StreakState? streak,
    Map<String, ChunkProgress>? chunkProgress,
    SessionPreset? sessionPreset,
    bool? onboardingComplete,
  }) {
    return UserMemorizationProgress(
      uid: uid,
      currentVerseReference:
          currentVerseReference ?? this.currentVerseReference,
      learningPaceVersesPerDay:
          learningPaceVersesPerDay ?? this.learningPaceVersesPerDay,
      streak: streak ?? this.streak,
      chunkProgress: chunkProgress ?? this.chunkProgress,
      sessionPreset: sessionPreset ?? this.sessionPreset,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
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
