import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _enabledKey = 'paedia_experimental_enabled';
const _dayIllustrationsKey = 'paedia_experimental_day_illustrations';
const _scriptureMemorizationKey = 'paedia_experimental_scripture_memorization';

/// User-controlled experimental feature flags (off by default).
class ExperimentalFeaturesSettings {
  const ExperimentalFeaturesSettings({
    this.enabled = false,
    this.dayIllustrations = false,
    this.scriptureMemorization = false,
  });

  final bool enabled;
  final bool dayIllustrations;
  final bool scriptureMemorization;

  bool get showDayIllustrations => enabled && dayIllustrations;

  bool get showScriptureMemorization => enabled && scriptureMemorization;

  ExperimentalFeaturesSettings copyWith({
    bool? enabled,
    bool? dayIllustrations,
    bool? scriptureMemorization,
  }) {
    return ExperimentalFeaturesSettings(
      enabled: enabled ?? this.enabled,
      dayIllustrations: dayIllustrations ?? this.dayIllustrations,
      scriptureMemorization:
          scriptureMemorization ?? this.scriptureMemorization,
    );
  }
}

class ExperimentalFeaturesNotifier
    extends StateNotifier<ExperimentalFeaturesSettings> {
  ExperimentalFeaturesNotifier({SharedPreferences? prefs})
      : _prefs = prefs,
        super(const ExperimentalFeaturesSettings()) {
    if (prefs != null) {
      _applyFromPrefs(prefs);
    } else {
      _load();
    }
  }

  SharedPreferences? _prefs;

  Future<void> _load() async {
    _prefs = await SharedPreferences.getInstance();
    _applyFromPrefs(_prefs!);
  }

  void _applyFromPrefs(SharedPreferences prefs) {
    state = ExperimentalFeaturesSettings(
      enabled: prefs.getBool(_enabledKey) ?? false,
      dayIllustrations: prefs.getBool(_dayIllustrationsKey) ?? false,
      scriptureMemorization: prefs.getBool(_scriptureMemorizationKey) ?? false,
    );
  }

  Future<void> setEnabled(bool value) async {
    state = state.copyWith(enabled: value);
    await (_prefs ??= await SharedPreferences.getInstance())
        .setBool(_enabledKey, value);
  }

  Future<void> setDayIllustrations(bool value) async {
    state = state.copyWith(dayIllustrations: value);
    await (_prefs ??= await SharedPreferences.getInstance())
        .setBool(_dayIllustrationsKey, value);
  }

  Future<void> setScriptureMemorization(bool value) async {
    state = state.copyWith(scriptureMemorization: value);
    await (_prefs ??= await SharedPreferences.getInstance())
        .setBool(_scriptureMemorizationKey, value);
  }
}

final experimentalFeaturesProvider = StateNotifierProvider<
    ExperimentalFeaturesNotifier, ExperimentalFeaturesSettings>(
  (ref) => ExperimentalFeaturesNotifier(),
);
