import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_scorekeeper/providers/settings_provider.dart';
import 'package:wizard_scorekeeper/screens/scoring_screen.dart';
import 'package:wizard_scorekeeper/screens/settings_screen.dart';
import 'package:wizard_scorekeeper/services/game_setup.dart';

import 'test_helpers.dart';

void main() {
  test('settings default to the system theme and a wake lock', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final settings = container.read(settingsProvider);

    expect(settings.themeMode, ThemeMode.system);
    expect(settings.keepScreenOn, isTrue);
  });

  test('settings persist across app restarts', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final preferences = await SharedPreferences.getInstance();
    final first = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
    );
    addTearDown(first.dispose);

    await first.read(settingsProvider.notifier).setThemeMode(ThemeMode.dark);
    await first.read(settingsProvider.notifier).setKeepScreenOn(false);

    final restarted = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
    );
    addTearDown(restarted.dispose);
    final settings = restarted.read(settingsProvider);
    expect(settings.themeMode, ThemeMode.dark);
    expect(settings.keepScreenOn, isFalse);
  });

  test('unknown stored values fall back to defaults', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      SettingsController.themeModeKey: 'sepia',
      SettingsController.keepScreenOnKey: 'yes',
    });
    final preferences = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
    );
    addTearDown(container.dispose);

    final settings = container.read(settingsProvider);
    expect(settings.themeMode, ThemeMode.system);
    expect(settings.keepScreenOn, isTrue);
  });

  testWidgets('choosing a theme in Settings updates the app immediately', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final preferences = await SharedPreferences.getInstance();
    await pumpApp(tester, preferences: preferences);

    await tapKey(tester, 'open-settings');
    expect(find.byType(SettingsScreen), findsOneWidget);
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    expect(preferences.getString(SettingsController.themeModeKey), 'dark');
  });

  testWidgets('turning off keep-screen-on stops wake lock requests', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      SettingsController.keepScreenOnKey: false,
    });
    final preferences = await SharedPreferences.getInstance();
    final wakeLock = FakeWakeLock();
    final game = createGame(playerNames: ['Alice', 'Bob', 'Carol']);

    await pumpScreen(
      tester,
      ScoringScreen(game: game),
      wakeLock: wakeLock,
      preferences: preferences,
    );
    await tester.pumpWidget(const SizedBox());

    expect(wakeLock.calls, isNot(contains(true)));
  });

  testWidgets('settings offer the scoring rules reference', (
    WidgetTester tester,
  ) async {
    await pumpScreen(tester, const SettingsScreen());

    await tapKey(tester, 'open-rules');

    expect(find.text('Scoring rules'), findsWidgets);
    expect(
      find.text('20 points plus 10 points for every trick taken.'),
      findsOneWidget,
    );
  });
}
