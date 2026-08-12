import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _enabledKey = 'paedia_experimental_enabled';
const _dayIllustrationsKey = 'paedia_experimental_day_illustrations';
const _themeAuditKey = 'paedia_experimental_theme_audit';

/// User-controlled experimental feature flags (off by default).
class ExperimentalFeaturesSettings {
  const ExperimentalFeaturesSettings({
    this.enabled = false,
    this.dayIllustrations = false,
    this.themeAudit = false,
  });

  final bool enabled;
  final bool dayIllustrations;
  final bool themeAudit;

  bool get showDayIllustrations => enabled && dayIllustrations;

  bool get showThemeAudit => enabled && themeAudit;

  ExperimentalFeaturesSettings copyWith({
    bool? enabled,
    bool? dayIllustrations,
    bool? themeAudit,
  }) {
    return ExperimentalFeaturesSettings(
      enabled: enabled ?? this.enabled,
      dayIllustrations: dayIllustrations ?? this.dayIllustrations,
      themeAudit: themeAudit ?? this.themeAudit,
    );
  }
}

class ExperimentalFeaturesNotifier
    extends StateNotifier<ExperimentalFeaturesSettings> {
  ExperimentalFeaturesNotifier() : super(const ExperimentalFeaturesSettings()) {
    _load();
  }

  SharedPreferences? _prefs;

  Future<void> _load() async {
    _prefs = await SharedPreferences.getInstance();
    state = ExperimentalFeaturesSettings(
      enabled: _prefs!.getBool(_enabledKey) ?? false,
      dayIllustrations: _prefs!.getBool(_dayIllustrationsKey) ?? false,
      themeAudit: _prefs!.getBool(_themeAuditKey) ?? false,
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

  Future<void> setThemeAudit(bool value) async {
    state = state.copyWith(themeAudit: value);
    await (_prefs ??= await SharedPreferences.getInstance())
        .setBool(_themeAuditKey, value);
  }
}

final experimentalFeaturesProvider = StateNotifierProvider<
    ExperimentalFeaturesNotifier, ExperimentalFeaturesSettings>(
  (ref) => ExperimentalFeaturesNotifier(),
);
