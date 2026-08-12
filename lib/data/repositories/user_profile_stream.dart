import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/data/models/user_profile.dart';

/// Resilient stream for the signed-in user's profile document.
///
/// Never surfaces Firestore listener errors to Riverpod — missing canonical
/// docs, legacy FlutterFlow document ids, and transient failures fall back to
/// [ensureUserProfileDocument] or auth-derived profile data.
Stream<UserProfile?> watchUserProfileStream(String uid) {
  if (uid.isEmpty) {
    return Stream.value(null);
  }

  final docRef = UsersRecord.collection.doc(uid);
  return docRef.snapshots().transform(
        StreamTransformer<DocumentSnapshot<Map<String, dynamic>>, UserProfile?>.fromHandlers(
          handleData: (snapshot, sink) {
            unawaited(
              _profileFromSnapshot(snapshot).then(
                sink.add,
                onError: (Object e, StackTrace st) {
                  debugPrint('watchUserProfileStream parse error: $e\n$st');
                  sink.add(profileFromAuthUser(uid));
                },
              ),
            );
          },
          handleError: (Object e, StackTrace st, sink) {
            debugPrint('watchUserProfileStream listener error: $e\n$st');
            unawaited(
              _recoverProfile(uid).then(
                sink.add,
                onError: (_, __) => sink.add(profileFromAuthUser(uid)),
              ),
            );
          },
        ),
      );
}

Future<UserProfile?> _profileFromSnapshot(
  DocumentSnapshot<Map<String, dynamic>> snapshot,
) async {
  if (snapshot.exists && snapshot.data() != null) {
    final record = safeGet(
      () => UsersRecord.fromSnapshot(snapshot),
      (e) => debugPrint('UsersRecord parse error (${snapshot.reference.path}): $e'),
    );
    if (record != null) {
      currentUserDocument = record;
      return UserProfile.fromRecord(record);
    }
  }

  return _recoverProfile(snapshot.reference.id);
}

Future<UserProfile?> _recoverProfile(String uid) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user != null && user.uid == uid) {
    await ensureUserProfileDocument(user);
    final refreshed = await UsersRecord.collection.doc(uid).get();
    if (refreshed.exists && refreshed.data() != null) {
      final record = safeGet(
        () => UsersRecord.fromSnapshot(refreshed),
        (e) => debugPrint('UsersRecord refresh parse error: $e'),
      );
      if (record != null) {
        currentUserDocument = record;
        return UserProfile.fromRecord(record);
      }
    }
  }

  return profileFromAuthUser(uid);
}

/// Minimal profile from Firebase Auth when Firestore is unavailable or empty.
UserProfile? profileFromAuthUser(String uid) {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null || user.uid != uid) return null;
  return UserProfile.fromAuthUser(user);
}
