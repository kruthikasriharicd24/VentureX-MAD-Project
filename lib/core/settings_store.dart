import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Typed, testable settings store — the Flutter counterpart of DataStore.
///
/// All keys live in one place and every write updates a listenable value so
/// the root widget can rebuild its theme without an app restart.
class SettingsStore {
  SettingsStore(this._prefs);

  final SharedPreferences _prefs;

  static const _themeModeKey = 'settings.theme_mode';
  static const _dynamicColorKey = 'settings.dynamic_color';
  static const _biometricsKey = 'settings.biometrics';
  static const _demoModeKey = 'demo_mode';
  static const _onboardingKey = 'settings.onboarding_complete';
  static const _designV2Key = 'settings.design_v2';
  static const _watchlistKey = 'settings.watchlist';
  static const _analyticsKey = 'settings.analytics_cache';
  static const String lastUpdatedKey = 'settings.analytics_last_updated';

  final ValueNotifier<VxThemeMode> themeMode = ValueNotifier(VxThemeMode.dark);
  final ValueNotifier<bool> dynamicColor = ValueNotifier(false);
  final ValueNotifier<bool> biometrics = ValueNotifier(false);
  final ValueNotifier<bool> demoMode = ValueNotifier(false);
  final ValueNotifier<bool> onboardingComplete = ValueNotifier(false);
  final ValueNotifier<List<int>> watchlist =
      ValueNotifier<List<int>>(const <int>[]);
  final ValueNotifier<DateTime?> lastUpdated = ValueNotifier(null);

  Future<void> load() async {
    // The dark fintech design is the product default. Existing installs migrate
    // to it once; after that the user's explicit choice in Profile wins.
    final hasDesignV2 = _prefs.getBool(_designV2Key) ?? false;
    final storedMode = _prefs.getInt(_themeModeKey);
    themeMode.value = hasDesignV2
        ? VxThemeMode.values[(storedMode ?? 2).clamp(0, VxThemeMode.values.length - 1)]
        : VxThemeMode.dark;
    if (!hasDesignV2) {
      await _prefs.setBool(_designV2Key, true);
    }
    dynamicColor.value = _prefs.getBool(_dynamicColorKey) ?? false;
    biometrics.value = _prefs.getBool(_biometricsKey) ?? false;
    demoMode.value = _prefs.getBool(_demoModeKey) ?? false;
    onboardingComplete.value = _prefs.getBool(_onboardingKey) ?? false;
    watchlist.value = _prefs
            .getStringList(_watchlistKey)
            ?.map(int.tryParse)
            .whereType<int>()
            .toList() ??
        const <int>[];
    final millis = _prefs.getInt(lastUpdatedKey);
    lastUpdated.value = millis == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(millis);
  }

  Future<void> setThemeMode(VxThemeMode mode) async {
    themeMode.value = mode;
    await _prefs.setInt(_themeModeKey, mode.index);
  }

  Future<void> setDynamicColor(bool enabled) async {
    dynamicColor.value = enabled;
    await _prefs.setBool(_dynamicColorKey, enabled);
  }

  Future<void> setBiometrics(bool enabled) async {
    biometrics.value = enabled;
    await _prefs.setBool(_biometricsKey, enabled);
  }

  Future<void> setDemoMode(bool enabled) async {
    demoMode.value = enabled;
    await _prefs.setBool(_demoModeKey, enabled);
  }

  Future<void> completeOnboarding() async {
    onboardingComplete.value = true;
    await _prefs.setBool(_onboardingKey, true);
  }

  bool isWatched(int companyId) => watchlist.value.contains(companyId);

  /// Toggles a company in the local watchlist. The write is small and local,
  /// and the notifier lets only the home/detail widgets rebuild.
  Future<void> toggleWatchlist(int companyId) async {
    final next = <int>{...watchlist.value};
    if (!next.add(companyId)) next.remove(companyId);
    final ids = next.toList()..sort();
    watchlist.value = List<int>.unmodifiable(ids);
    await _prefs.setStringList(
      _watchlistKey,
      ids.map((id) => id.toString()).toList(),
    );
  }

  Future<void> markAnalyticsUpdated(DateTime when) async {
    lastUpdated.value = when;
    await _prefs.setInt(lastUpdatedKey, when.millisecondsSinceEpoch);
    await _prefs.setBool(_analyticsKey, true);
  }

  Listenable get settingsListenable => Listenable.merge([
        themeMode,
        dynamicColor,
        biometrics,
        demoMode,
        onboardingComplete,
        lastUpdated,
      ]);

  void dispose() {
    themeMode.dispose();
    dynamicColor.dispose();
    biometrics.dispose();
    demoMode.dispose();
    onboardingComplete.dispose();
    watchlist.dispose();
    lastUpdated.dispose();
  }
}

enum VxThemeMode { system, light, dark }
