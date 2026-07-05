/// User streak state for memorization sessions.
class StreakState {
  const StreakState({
    this.current = 0,
    this.longest = 0,
    this.lastSessionDate,
    this.freezesRemaining = 1,
  });

  final int current;
  final int longest;
  final DateTime? lastSessionDate;
  final int freezesRemaining;

  StreakState copyWith({
    int? current,
    int? longest,
    DateTime? lastSessionDate,
    int? freezesRemaining,
  }) {
    return StreakState(
      current: current ?? this.current,
      longest: longest ?? this.longest,
      lastSessionDate: lastSessionDate ?? this.lastSessionDate,
      freezesRemaining: freezesRemaining ?? this.freezesRemaining,
    );
  }
}

const minimumSessionDuration = Duration(minutes: 3);

DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

/// Updates streak after a completed session of at least [minimumSessionDuration].
StreakState updateStreak(
  StreakState streak,
  DateTime sessionDate,
  Duration sessionDuration, {
  bool streakEnabled = true,
}) {
  if (!streakEnabled || sessionDuration < minimumSessionDuration) {
    return streak;
  }

  final today = _dateOnly(sessionDate);
  final last = streak.lastSessionDate == null
      ? null
      : _dateOnly(streak.lastSessionDate!);

  if (last != null && last == today) {
    return streak;
  }

  var current = streak.current;
  var freezes = streak.freezesRemaining;

  if (last == null) {
    current = 1;
  } else {
    final gap = today.difference(last).inDays;
    if (gap == 1) {
      current = streak.current + 1;
    } else if (gap == 2 && freezes > 0) {
      current = streak.current + 1;
      freezes -= 1;
    } else if (gap > 1) {
      current = 1;
    }
  }

  final longest = current > streak.longest ? current : streak.longest;
  return streak.copyWith(
    current: current,
    longest: longest,
    lastSessionDate: today,
    freezesRemaining: freezes,
  );
}
