import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/settings_provider.dart';

/// Keeps the display awake while [child] is shown, if the user enabled it.
class KeepScreenOn extends ConsumerStatefulWidget {
  final Widget child;

  const KeepScreenOn({super.key, required this.child});

  @override
  ConsumerState<KeepScreenOn> createState() => _KeepScreenOnState();
}

class _KeepScreenOnState extends ConsumerState<KeepScreenOn> {
  late final ScreenWakeLock _wakeLock;
  bool _enabled = false;

  @override
  void initState() {
    super.initState();
    _wakeLock = ref.read(screenWakeLockProvider);
    ref.listenManual<bool>(
      settingsProvider.select((settings) => settings.keepScreenOn),
      (_, enable) {
        _enabled = enable;
        _wakeLock.toggle(enable: enable);
      },
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    if (_enabled) {
      _wakeLock.toggle(enable: false);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
