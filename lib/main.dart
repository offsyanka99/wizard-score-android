import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'providers/settings_provider.dart';
import 'screens/home_screen.dart';
import 'services/game_storage.dart';
import 'theme/app_theme.dart';
import 'widgets/app_info.dart';

export 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Draw behind the system bars; every screen pads itself with SafeArea.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final preferences = await SharedPreferences.getInstance();
  final storage = GameStorage(preferences);
  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
      child: MyApp(storage: storage),
    ),
  );
}

class MyApp extends ConsumerStatefulWidget {
  final GameStorage? storage;

  const MyApp({super.key, this.storage});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  final RouteObserver<PageRoute> _routeObserver = RouteObserver<PageRoute>();

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(
      settingsProvider.select((settings) => settings.themeMode),
    );
    return MaterialApp(
      title: appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      navigatorObservers: [_routeObserver],
      home: HomeScreen(storage: widget.storage, routeObserver: _routeObserver),
    );
  }
}
