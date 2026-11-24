import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:venturex/core/settings_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('typed settings survive a reload', () async {
    SharedPreferences.setMockInitialValues({});
    final first = SettingsStore(await SharedPreferences.getInstance());
    await first.load();
    await first.setThemeMode(VxThemeMode.dark);
    await first.setDynamicColor(true);
    await first.setBiometrics(true);
    await first.setDemoMode(true);
    await first.completeOnboarding();
    await first.toggleWatchlist(9);
    await first.toggleWatchlist(3);
    await first.toggleWatchlist(9);
    await first.markAnalyticsUpdated(DateTime.fromMillisecondsSinceEpoch(1234));

    final second = SettingsStore(await SharedPreferences.getInstance());
    await second.load();
    expect(second.themeMode.value, VxThemeMode.dark);
    expect(second.dynamicColor.value, isTrue);
    expect(second.biometrics.value, isTrue);
    expect(second.demoMode.value, isTrue);
    expect(second.onboardingComplete.value, isTrue);
    expect(second.watchlist.value, [3]);
    expect(second.isWatched(3), isTrue);
    expect(second.isWatched(9), isFalse);
    expect(second.lastUpdated.value?.millisecondsSinceEpoch, 1234);

    first.dispose();
    second.dispose();
  });
}
