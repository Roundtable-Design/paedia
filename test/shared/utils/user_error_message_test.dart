import 'package:flutter_test/flutter_test.dart';
import 'package:paedia/shared/utils/user_error_message.dart';

void main() {
  test('userFriendlyError maps network failures', () {
    expect(
      userFriendlyError(Exception('SocketException: connection refused')),
      contains('internet connection'),
    );
  });

  test('userFriendlyError maps permission failures', () {
    expect(
      userFriendlyError(Exception('cloud_firestore/permission-denied')),
      contains('permission'),
    );
  });

  test('userFriendlyError maps blocked client requests', () {
    expect(
      userFriendlyError(Exception('net::ERR_BLOCKED_BY_CLIENT')),
      contains('browser extension'),
    );
  });

  test('userFriendlyError maps missing profile parse errors', () {
    expect(
      userFriendlyError(
        Exception('type Null is not a subtype of Map<String, dynamic>'),
      ),
      contains('profile could not be found'),
    );
  });

  test('userFriendlyError provides generic fallback', () {
    expect(
      userFriendlyError(Exception('unknown xyz')),
      'Something went wrong. Please try again.',
    );
  });
}
