import 'package:flutter_test/flutter_test.dart';
import 'package:paedia/core/features/experimental_features.dart';

void main() {
  group('ExperimentalFeaturesSettings', () {
    test('showThemeAudit requires master switch and theme audit flag', () {
      const off = ExperimentalFeaturesSettings();
      expect(off.showThemeAudit, isFalse);

      const enabledOnly = ExperimentalFeaturesSettings(enabled: true);
      expect(enabledOnly.showThemeAudit, isFalse);

      const both = ExperimentalFeaturesSettings(
        enabled: true,
        themeAudit: true,
      );
      expect(both.showThemeAudit, isTrue);
    });

    test('copyWith preserves unspecified fields', () {
      const original = ExperimentalFeaturesSettings(
        enabled: true,
        dayIllustrations: true,
      );

      final updated = original.copyWith(themeAudit: true);

      expect(updated.enabled, isTrue);
      expect(updated.dayIllustrations, isTrue);
      expect(updated.themeAudit, isTrue);
    });
  });
}
