import 'package:flutter_test/flutter_test.dart';
import 'package:paedia/shared/widgets/paedia_bottom_nav.dart';

void main() {
  group('PaediaBottomNav', () {
    test('shows 4 items when memorization tab hidden', () {
      final nav = PaediaBottomNav(currentIndex: 1, onTap: _noop);
      expect(nav.showMemorizationTab, isFalse);
    });

    test('navIndexForBranchIndex clamps memorize branch when hidden', () {
      expect(
        PaediaBottomNav.navIndexForBranchIndex(4, showMemorization: false),
        1,
      );
    });

    test('navIndexForBranchIndex preserves memorize branch when shown', () {
      expect(
        PaediaBottomNav.navIndexForBranchIndex(4, showMemorization: true),
        4,
      );
    });
  });
}

void _noop(int _) {}
