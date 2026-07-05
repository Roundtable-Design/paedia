import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:paedia/features/memorization/data/memorization_models.dart';

/// Syncs memorization progress to Firestore for mainstay sharing.
class MemorizationFirestoreSync {
  MemorizationFirestoreSync({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _summaryRef(String uid) =>
      _firestore.collection('users').doc(uid).collection('memorization').doc('summary');

  DocumentReference<Map<String, dynamic>> _progressRef(String uid) =>
      _firestore.collection('users').doc(uid).collection('memorization').doc('progress');

  /// Writes a privacy-conscious summary and optional full progress doc.
  Future<void> syncProgress({
    required UserMemorizationProgress progress,
    required MemorizationPassage? passage,
    required double completionPercent,
  }) async {
    if (progress.uid.isEmpty) return;

    final share = progress.accountabilitySettings.shareWithMainstay;
    final summary = <String, dynamic>{
      'passageTitle': passage?.title ?? progress.selectedPassageId,
      'completionPercent': completionPercent,
      'currentStreak': progress.preferences.streakEnabled
          ? progress.streak.current
          : 0,
      'longestStreak': progress.streak.longest,
      'lastPracticed': progress.streak.lastSessionDate?.toIso8601String(),
      'knownScripturesCount': progress.knownScriptures.length,
      'chunksDue': progress.chunkProgress.values
          .where(
            (c) =>
                c.srs.nextReviewDate != null &&
                !c.srs.nextReviewDate!.isAfter(DateTime.now()),
          )
          .length,
      'shareEnabled': share,
      if (progress.accountabilitySettings.mainstayUid != null)
        'mainstayUid': progress.accountabilitySettings.mainstayUid,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    await _summaryRef(progress.uid).set(summary, SetOptions(merge: true));

    if (share) {
      await _progressRef(progress.uid).set(
        {
          'selectedPassageId': progress.selectedPassageId,
          'currentVerseReference': progress.currentVerseReference,
          'onboardingComplete': progress.onboardingComplete,
          'streakEnabled': progress.preferences.streakEnabled,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }
  }

  /// Read-only summary for a mainstay viewing a member's progress.
  Future<Map<String, dynamic>?> fetchSharedSummary(String memberUid) async {
    final snap = await _summaryRef(memberUid).get();
    if (!snap.exists) return null;
    final data = snap.data();
    if (data == null || data['shareEnabled'] != true) return null;
    return data;
  }
}
