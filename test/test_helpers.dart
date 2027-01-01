import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_scorekeeper/main.dart';
import 'package:wizard_scorekeeper/providers/settings_provider.dart';
import 'package:wizard_scorekeeper/services/game_storage.dart';
import 'package:wizard_scorekeeper/theme/app_theme.dart';

/// Records wake-lock requests instead of calling the platform plugin.
class FakeWakeLock extends ScreenWakeLock {
  final List<bool> calls = <bool>[];

  FakeWakeLock();

  @override
  Future<void> toggle({required bool enable}) async {
    calls.add(enable);
  }
}

/// Pumps a single screen with the app theme and the providers it needs.
Future<void> pumpScreen(
  WidgetTester tester,
  Widget home, {
  FakeWakeLock? wakeLock,
  SharedPreferences? preferences,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        screenWakeLockProvider.overrideWithValue(wakeLock ?? FakeWakeLock()),
        if (preferences != null)
          sharedPreferencesProvider.overrideWithValue(preferences),
      ],
      child: MaterialApp(theme: AppTheme.light(), home: home),
    ),
  );
}

/// Pumps the whole app, as `main()` does, backed by [storage].
Future<void> pumpApp(
  WidgetTester tester, {
  GameStorage? storage,
  FakeWakeLock? wakeLock,
  SharedPreferences? preferences,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        screenWakeLockProvider.overrideWithValue(wakeLock ?? FakeWakeLock()),
        if (preferences != null)
          sharedPreferencesProvider.overrideWithValue(preferences),
      ],
      child: MyApp(storage: storage),
    ),
  );
  await tester.pumpAndSettle();
}

/// Scrolls [finder] into view and enters [value].
Future<void> enterField(
  WidgetTester tester,
  Finder finder,
  String value,
) async {
  await tester.ensureVisible(finder);
  await tester.enterText(finder, value);
  await tester.pump();
}

/// Scrolls the widget with [key] into view, taps it and settles.
Future<void> tapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Reads the text of the [Text] widget with [key].
String textOf(WidgetTester tester, String key) {
  return tester.widget<Text>(find.byKey(ValueKey(key))).data ?? '';
}

/// Returns the button with [key] regardless of its Material button style.
ButtonStyleButton buttonByKey(WidgetTester tester, String key) {
  return tester.widget<ButtonStyleButton>(find.byKey(ValueKey(key)));
}
