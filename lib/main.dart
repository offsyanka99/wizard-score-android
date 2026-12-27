import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/home_screen.dart';
import 'services/game_storage.dart';
import 'theme/app_theme.dart';

export 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  final storage = GameStorage(preferences);
  runApp(ProviderScope(child: MyApp(storage: storage)));
}

class MyApp extends StatefulWidget {
  final GameStorage? storage;

  const MyApp({super.key, this.storage});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final RouteObserver<PageRoute> _routeObserver = RouteObserver<PageRoute>();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wizard Scorekeeper',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      navigatorObservers: [_routeObserver],
      home: HomeScreen(storage: widget.storage, routeObserver: _routeObserver),
    );
  }
}
