/// Chunk progress snapshot for memory health calculation.
class ChunkProgressSnapshot {
  const ChunkProgressSnapshot({
    required this.masteryLevel,
    required this.srsIntervalDays,
  });

  final int masteryLevel;
  final double srsIntervalDays;
}

/// Percentage of chunks at mastery >= 4 with SRS interval > 14 days (0–100).
double memoryHealthScore(List<ChunkProgressSnapshot> chunks) {
  if (chunks.isEmpty) return 0;

  final healthy = chunks
      .where(
        (c) => c.masteryLevel >= 4 && c.srsIntervalDays > 14,
      )
      .length;

  return (healthy / chunks.length) * 100;
}
