import 'package:flutter_test/flutter_test.dart';
import 'package:paedia/core/features/experimental_features.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('ExperimentalFeaturesSettings.showScriptureMemorization', () {
    test('off when master and feature are false', () {
      const settings = ExperimentalFeaturesSettings();
      expect(settings.showScriptureMemorization, isFalse);
    });

    test('off when only master is on', () {
      const settings = ExperimentalFeaturesSettings(enabled: true);
      expect(settings.showScriptureMemorization, isFalse);
    });

    test('off when only feature is on', () {
      const settings =
          ExperimentalFeaturesSettings(scriptureMemorization: true);
      expect(settings.showScriptureMemorization, isFalse);
    });

    test('on when master and feature are on', () {
      const settings = ExperimentalFeaturesSettings(
        enabled: true,
        scriptureMemorization: true,
      );
      expect(settings.showScriptureMemorization, isTrue);
    });
  });

  group('ExperimentalFeaturesNotifier', () {
    test('persists scripture memorization toggle', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final notifier = ExperimentalFeaturesNotifier(prefs: prefs);

      await notifier.setEnabled(true);
      await notifier.setScriptureMemorization(true);

      expect(notifier.state.showScriptureMemorization, isTrue);
      expect(
        prefs.getBool('paedia_experimental_scripture_memorization'),
        isTrue,
      );
    });
  });
}
