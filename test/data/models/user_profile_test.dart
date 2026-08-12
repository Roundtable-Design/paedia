import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paedia/data/models/user_profile.dart';

class _FakeUser implements User {
  _FakeUser({
    required this.uid,
    this.email,
    this.displayName,
    this.photoURL,
  });

  @override
  final String uid;

  @override
  final String? email;

  @override
  final String? displayName;

  @override
  final String? photoURL;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('UserProfile.fromAuthUser maps Firebase Auth fields', () {
    final profile = UserProfile.fromAuthUser(
      _FakeUser(
        uid: 'abc',
        email: 'user@example.com',
        displayName: 'Test User',
        photoURL: 'https://example.com/photo.jpg',
      ),
    );

    expect(profile.uid, 'abc');
    expect(profile.email, 'user@example.com');
    expect(profile.displayName, 'Test User');
    expect(profile.photoUrl, 'https://example.com/photo.jpg');
    expect(profile.hasGender, isFalse);
    expect(profile.hasStartDate, isFalse);
  });
}
