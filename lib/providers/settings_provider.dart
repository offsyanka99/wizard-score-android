import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// The app's preferences store. `main()` overrides this with a real instance;
/// without an override settings still work but are not persisted.
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

/// User-adjustable app preferences.
@immutable
class AppSettings {
  final ThemeMode themeMode;

  /// Prevents the display from sleeping while a game is being scored.
  final bool keepScreenOn;

  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.keepScreenOn = true,
  });

  AppSettings copyWith({ThemeMode? themeMode, bool? keepScreenOn}) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      keepScreenOn: keepScreenOn ?? this.keepScreenOn,
    );
  }
}

/// Loads and persists [AppSettings].
class SettingsController extends Notifier<AppSettings> {
  static const String themeModeKey = 'wizard_scorekeeper.settings.themeMode';
  static const String keepScreenOnKey =
      'wizard_scorekeeper.settings.keepScreenOn';

  @override
  AppSettings build() {
    final preferences = ref.watch(sharedPreferencesProvider);
    if (preferences == null) {
      return const AppSettings();
    }
    final storedMode = preferences.get(themeModeKey);
    final storedKeepScreenOn = preferences.get(keepScreenOnKey);
    return AppSettings(
      themeMode: ThemeMode.values.firstWhere(
        (mode) => mode.name == storedMode,
        orElse: () => ThemeMode.system,
      ),
      keepScreenOn: storedKeepScreenOn is bool ? storedKeepScreenOn : true,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await ref
        .read(sharedPreferencesProvider)
        ?.setString(themeModeKey, mode.name);
  }

  Future<void> setKeepScreenOn(bool value) async {
    state = state.copyWith(keepScreenOn: value);
    await ref.read(sharedPreferencesProvider)?.setBool(keepScreenOnKey, value);
  }
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

/// Keeps the screen awake; failures are ignored because it is a convenience.
class ScreenWakeLock {
  const ScreenWakeLock();

  Future<void> toggle({required bool enable}) async {
    try {
      await WakelockPlus.toggle(enable: enable);
    } on Object {
      // Not every platform or test environment supports a wake lock.
    }
  }
}

final screenWakeLockProvider = Provider<ScreenWakeLock>(
  (ref) => const ScreenWakeLock(),
);
