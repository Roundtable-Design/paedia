import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:paedia/core/features/experimental_features.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Riverpod overrides for scripture memorization feature-flag tests.
Future<List<Override>> scriptureMemorizationOverrides({
  required bool enabled,
}) async {
  SharedPreferences.setMockInitialValues({
    'paedia_experimental_enabled': enabled,
    'paedia_experimental_scripture_memorization': enabled,
  });
  final prefs = await SharedPreferences.getInstance();
  return [
    experimentalFeaturesProvider.overrideWith(
      (ref) => ExperimentalFeaturesNotifier(prefs: prefs),
    ),
  ];
}

ExperimentalFeaturesSettings experimentalSettings({
  bool enabled = false,
  bool scriptureMemorization = false,
}) {
  return ExperimentalFeaturesSettings(
    enabled: enabled,
    scriptureMemorization: scriptureMemorization,
  );
}
