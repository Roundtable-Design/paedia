import 'package:flutter_test/flutter_test.dart';
import 'package:paedia/core/domain/date_math.dart';
import 'package:paedia/shared/utils/copy_content.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('copyTextToClipboard', () {
    test('returns false for empty or whitespace-only text', () async {
      expect(await copyTextToClipboard(''), isFalse);
      expect(await copyTextToClipboard('   '), isFalse);
    });

    test('returns true for non-empty text', () async {
      expect(await copyTextToClipboard('  Hello Paedia  '), isTrue);
    });
  });

  /// Manual QA matrix — verify on each platform after changes:
  ///
  /// | Platform | Reflections today | Past day accordion | Manual section |
  /// |----------|-------------------|--------------------|----------------|
  /// | Web      | Copy all + per-section buttons; drag-select on preamble | Copy all when expanded | Copy on header; drag-select in body |
  /// | iOS      | Same; snackbar confirms copy | Same | Same |
  /// | Android  | Same; snackbar confirms copy | Same | Same |
  ///
  /// PDF menu: today's PDF, tomorrow's PDF (days 1–89), e-reader help dialog.
  group('copy QA matrix (automated prerequisites)', () {
    test('copyTextToClipboard accepts multi-line reflection payloads', () async {
      const payload = 'Scripture\n\nTrust in the Lord with all your heart.';
      expect(await copyTextToClipboard(payload), isTrue);
    });
  });
}
