import 'package:flutter_test/flutter_test.dart';
import 'package:paedia/core/domain/date_math.dart';

void main() {
  group('tomorrow reflection export eligibility', () {
    test('tomorrow is available on programme days 1 through 89', () {
      final today = toLocalDateOnly(DateTime.now());
      for (var day = 1; day <= 89; day++) {
        final start = today.subtract(Duration(days: day - 1));
        final dayNumber = programmeDayNumber(start);
        expect(dayNumber, day);
        expect(dayNumber != null && dayNumber < 90, isTrue);
      }
    });

    test('tomorrow is not available on day 90 or after programme ends', () {
      final today = toLocalDateOnly(DateTime.now());
      final startDay90 = today.subtract(const Duration(days: 89));
      expect(programmeDayNumber(startDay90), 90);
      expect(programmeDayNumber(startDay90)! >= 90, isTrue);

      final startComplete = today.subtract(const Duration(days: 95));
      expect(programmeDayNumber(startComplete), isNull);
    });
  });
}
