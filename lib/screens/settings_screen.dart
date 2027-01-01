import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/settings_provider.dart';
import '../widgets/app_info.dart';

/// App-wide preferences: appearance and in-game behavior.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);

    Widget sectionTitle(String text) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
        child: Text(
          text,
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    sectionTitle('Appearance'),
                    SegmentedButton<ThemeMode>(
                      key: const ValueKey('theme-mode'),
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.system,
                          icon: Icon(Icons.brightness_auto_outlined),
                          label: Text('System'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          icon: Icon(Icons.light_mode_outlined),
                          label: Text('Light'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          icon: Icon(Icons.dark_mode_outlined),
                          label: Text('Dark'),
                        ),
                      ],
                      selected: {settings.themeMode},
                      onSelectionChanged: (selection) =>
                          controller.setThemeMode(selection.first),
                    ),
                    sectionTitle('During a game'),
                    Card(
                      child: SwitchListTile(
                        key: const ValueKey('keep-screen-on'),
                        secondary: const Icon(Icons.smartphone_outlined),
                        title: const Text('Keep screen on'),
                        subtitle: const Text(
                          'Stops the display from sleeping while you score.',
                        ),
                        value: settings.keepScreenOn,
                        onChanged: controller.setKeepScreenOn,
                      ),
                    ),
                    sectionTitle('Help'),
                    Card(
                      child: Column(
                        children: [
                          ListTile(
                            key: const ValueKey('open-rules'),
                            leading: const Icon(Icons.menu_book_outlined),
                            title: const Text('Scoring rules'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => showScoringRulesSheet(context),
                          ),
                          const Divider(indent: 16, endIndent: 16),
                          ListTile(
                            key: const ValueKey('settings-about'),
                            leading: const Icon(Icons.info_outline),
                            title: const Text('About'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => showAppAboutDialog(context),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
