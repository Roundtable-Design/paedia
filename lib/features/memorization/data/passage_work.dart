import 'package:paedia/features/memorization/data/bible_books.dart';
import 'package:paedia/features/memorization/data/memorization_models.dart';
import 'package:paedia/features/memorization/domain/srs_scheduler.dart';

/// One passage the user is learning, with its own progress (like a document).
class PassageWork {
  const PassageWork({
    required this.id,
    required this.title,
    required this.selectedPassageId,
    this.customPassageSpec,
    this.currentVerseReference = 'Matthew 5:1',
    this.chunkProgress = const {},
    required this.createdAt,
    required this.lastOpenedAt,
  });

  factory PassageWork.fromJson(Map<String, dynamic> json) {
    final customJson = json['customPassageSpec'] as Map<String, dynamic>?;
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

    return PassageWork(
      id: json['id'] as String,
      title: json['title'] as String,
      selectedPassageId: json['selectedPassageId'] as String? ?? 'custom',
      customPassageSpec: customJson != null
          ? CustomPassageSpec.fromJson(customJson)
          : null,
      currentVerseReference:
          json['currentVerseReference'] as String? ?? 'Matthew 5:1',
      chunkProgress: chunkProgress,
      createdAt: DateTime.parse(json['createdAt'] as String),
      lastOpenedAt: DateTime.parse(json['lastOpenedAt'] as String),
    );
  }

  final String id;
  final String title;
  final String selectedPassageId;
  final CustomPassageSpec? customPassageSpec;
  final String currentVerseReference;
  final Map<String, ChunkProgress> chunkProgress;
  final DateTime createdAt;
  final DateTime lastOpenedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'selectedPassageId': selectedPassageId,
        if (customPassageSpec != null)
          'customPassageSpec': customPassageSpec!.toJson(),
        'currentVerseReference': currentVerseReference,
        'createdAt': createdAt.toIso8601String(),
        'lastOpenedAt': lastOpenedAt.toIso8601String(),
        'chunkProgress': chunkProgress.map(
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

  PassageWork copyWith({
    String? title,
    String? selectedPassageId,
    CustomPassageSpec? customPassageSpec,
    String? currentVerseReference,
    Map<String, ChunkProgress>? chunkProgress,
    DateTime? lastOpenedAt,
  }) {
    return PassageWork(
      id: id,
      title: title ?? this.title,
      selectedPassageId: selectedPassageId ?? this.selectedPassageId,
      customPassageSpec: customPassageSpec ?? this.customPassageSpec,
      currentVerseReference:
          currentVerseReference ?? this.currentVerseReference,
      chunkProgress: chunkProgress ?? this.chunkProgress,
      createdAt: createdAt,
      lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
    );
  }

  double completionPercent(MemorizationPassage passage) {
    if (passage.chunks.isEmpty) return 0;
    final introduced =
        chunkProgress.values.where((p) => p.introducedDate != null).length;
    return (introduced / passage.chunks.length) * 100;
  }
}
