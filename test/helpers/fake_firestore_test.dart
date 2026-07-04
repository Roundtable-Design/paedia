import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('FakeFirebaseFirestore writes and reads documents', () async {
    final firestore = FakeFirebaseFirestore();
    await firestore.collection('users').doc('test-uid').set({
      'email': 'test@example.com',
      'display_name': 'Test User',
    });

    final doc = await firestore.collection('users').doc('test-uid').get();
    expect(doc.exists, isTrue);
    expect(doc.data()?['email'], 'test@example.com');
  });
}
