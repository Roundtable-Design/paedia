import 'package:paedia/features/memorization/domain/srs_scheduler.dart';

/// How often to revisit a scripture the user already knows.
enum ReviewCadence {
  daily,
  every3Days,
  weekly,
  monthly,
  custom,
}

int intervalDaysForCadence(ReviewCadence cadence, {int? customDays}) {
  switch (cadence) {
    case ReviewCadence.daily:
      return 1;
    case ReviewCadence.every3Days:
      return 3;
    case ReviewCadence.weekly:
      return 7;
    case ReviewCadence.monthly:
      return 30;
    case ReviewCadence.custom:
      return (customDays ?? 7).clamp(1, 365);
  }
}

String reviewCadenceLabel(ReviewCadence cadence) {
  switch (cadence) {
    case ReviewCadence.daily:
      return 'Daily';
    case ReviewCadence.every3Days:
      return 'Every 3 days';
    case ReviewCadence.weekly:
      return 'Weekly';
    case ReviewCadence.monthly:
      return 'Monthly';
    case ReviewCadence.custom:
      return 'Custom interval';
  }
}

/// A scripture the user marked as already known, with its own review schedule.
class KnownScripture {
  const KnownScripture({
    required this.id,
    required this.reference,
    required this.text,
    required this.cadence,
    required this.srs,
    required this.addedAt,
    this.customIntervalDays,
  });

  factory KnownScripture.fromJson(Map<String, dynamic> json) {
    final srsJson = json['srs'] as Map<String, dynamic>? ?? {};
    return KnownScripture(
      id: json['id'] as String,
      reference: json['reference'] as String,
      text: json['text'] as String,
      cadence: ReviewCadence.values.byName(
        json['cadence'] as String? ?? ReviewCadence.weekly.name,
      ),
      customIntervalDays: json['customIntervalDays'] as int?,
      addedAt: DateTime.parse(json['addedAt'] as String),
      srs: SrsState(
        intervalDays: (srsJson['intervalDays'] as num?)?.toDouble() ?? 7,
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

  final String id;
  final String reference;
  final String text;
  final ReviewCadence cadence;
  final int? customIntervalDays;
  final SrsState srs;
  final DateTime addedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'reference': reference,
        'text': text,
        'cadence': cadence.name,
        if (customIntervalDays != null)
          'customIntervalDays': customIntervalDays,
        'addedAt': addedAt.toIso8601String(),
        'srs': {
          'intervalDays': srs.intervalDays,
          'easeFactor': srs.easeFactor,
          'reviewCount': srs.reviewCount,
          'nextReviewDate': srs.nextReviewDate?.toIso8601String(),
          'lastRating': srs.lastRating?.name,
        },
      };

  KnownScripture copyWith({
    String? reference,
    String? text,
    ReviewCadence? cadence,
    int? customIntervalDays,
    SrsState? srs,
  }) {
    return KnownScripture(
      id: id,
      reference: reference ?? this.reference,
      text: text ?? this.text,
      cadence: cadence ?? this.cadence,
      customIntervalDays: customIntervalDays ?? this.customIntervalDays,
      srs: srs ?? this.srs,
      addedAt: addedAt,
    );
  }
}

SrsState initialSrsForCadence(ReviewCadence cadence, DateTime now,
    {int? customDays}) {
  final days = intervalDaysForCadence(cadence, customDays: customDays);
  return SrsState(
    intervalDays: days.toDouble(),
    nextReviewDate: now.add(Duration(days: days)),
  );
}
