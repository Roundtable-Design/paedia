/// Spaced-repetition rating after a review.
enum SrsRating { again, hard, good, easy }

/// Per-chunk SRS scheduling state.
class SrsState {
  const SrsState({
    this.intervalDays = 0,
    this.easeFactor = 2.5,
    this.reviewCount = 0,
    this.nextReviewDate,
    this.lastRating,
  });

  final double intervalDays;
  final double easeFactor;
  final int reviewCount;
  final DateTime? nextReviewDate;
  final SrsRating? lastRating;

  static const goodIntervals = [1.0, 3.0, 7.0, 14.0, 30.0, 90.0];

  SrsState copyWith({
    double? intervalDays,
    double? easeFactor,
    int? reviewCount,
    DateTime? nextReviewDate,
    SrsRating? lastRating,
  }) {
    return SrsState(
      intervalDays: intervalDays ?? this.intervalDays,
      easeFactor: easeFactor ?? this.easeFactor,
      reviewCount: reviewCount ?? this.reviewCount,
      nextReviewDate: nextReviewDate ?? this.nextReviewDate,
      lastRating: lastRating ?? this.lastRating,
    );
  }
}

/// Applies an SRS rating and returns updated state with [nextReviewDate] from [now].
SrsState applySrsRating(SrsState state, SrsRating rating, DateTime now) {
  switch (rating) {
    case SrsRating.again:
      return state.copyWith(
        intervalDays: 1,
        reviewCount: state.reviewCount + 1,
        nextReviewDate: now.add(const Duration(days: 1)),
        lastRating: rating,
      );
    case SrsRating.hard:
      final interval = (state.intervalDays * 0.5).clamp(1.0, 90.0);
      return state.copyWith(
        intervalDays: interval,
        reviewCount: state.reviewCount + 1,
        nextReviewDate: now.add(Duration(hours: (interval * 24).round())),
        lastRating: rating,
      );
    case SrsRating.good:
      final nextIndex =
          state.reviewCount.clamp(0, SrsState.goodIntervals.length - 1);
      final interval = SrsState.goodIntervals[nextIndex];
      return state.copyWith(
        intervalDays: interval,
        reviewCount: state.reviewCount + 1,
        nextReviewDate: now.add(Duration(hours: (interval * 24).round())),
        lastRating: rating,
      );
    case SrsRating.easy:
      final interval = (state.intervalDays * 1.5).clamp(1.0, 90.0);
      return state.copyWith(
        intervalDays: interval,
        easeFactor: state.easeFactor + 0.1,
        reviewCount: state.reviewCount + 1,
        nextReviewDate: now.add(Duration(hours: (interval * 24).round())),
        lastRating: rating,
      );
  }
}

bool isChunkDueForReview(SrsState state, DateTime now) {
  final due = state.nextReviewDate;
  if (due == null) return true;
  return !due.isAfter(now);
}
