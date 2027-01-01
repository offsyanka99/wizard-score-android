import 'package:material_ui/material_ui.dart';

import '../models/game_library.dart';
import '../models/game_session.dart';
import '../services/game_storage.dart';
import '../services/result_share.dart';
import '../services/standings.dart';
import '../services/statistics.dart';
import '../theme/app_colors.dart';
import '../widgets/app_info.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/player_avatar.dart';
import 'new_game_screen.dart';
import 'results_screen.dart';
import 'scoring_screen.dart';
import 'settings_screen.dart';
import 'statistics_screen.dart';

/// The app entry point, including saved-game resume and history actions.
class HomeScreen extends StatefulWidget {
  final GameStorage? storage;
  final RouteObserver<PageRoute>? routeObserver;
  final ShareTextHandler? shareTextHandler;

  const HomeScreen({
    super.key,
    this.storage,
    this.routeObserver,
    this.shareTextHandler,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with RouteAware {
  GameLibrary? _library;
  bool _isLoading = false;
  String? _loadError;
  PageRoute? _subscribedRoute;

  @override
  void initState() {
    super.initState();
    if (widget.storage != null) {
      _isLoading = true;
      _loadLibrary(notify: false);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final observer = widget.routeObserver;
    final route = ModalRoute.of(context);
    if (observer == null || route is! PageRoute || route == _subscribedRoute) {
      return;
    }
    if (_subscribedRoute != null) {
      observer.unsubscribe(this);
    }
    observer.subscribe(this, route);
    _subscribedRoute = route;
  }

  @override
  void dispose() {
    widget.routeObserver?.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() {
    _loadLibrary();
  }

  Future<void> _loadLibrary({bool notify = true}) async {
    final storage = widget.storage;
    if (storage == null) {
      return;
    }
    if (notify && mounted) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    }
    try {
      final library = await storage.loadLibrary();
      if (mounted) {
        setState(() {
          _library = library;
          _isLoading = false;
          _loadError = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadError = 'Could not load saved games.';
          _isLoading = false;
        });
      }
    }
  }

  bool get _canStartNew {
    return widget.storage == null ||
        (_library != null && !_isLoading && _loadError == null);
  }

  /// Transient action failures are reported without hiding the saved games.
  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  List<String>? get _recentPlayerNames {
    final library = _library;
    final recent =
        library?.currentGame ??
        (library == null || library.pastGames.isEmpty
            ? null
            : library.pastGames.first);
    return recent?.game.players.map((player) => player.name).toList();
  }

  Future<void> _onNewGame() async {
    final current = _library?.currentGame;
    if (current == null) {
      _openNewGame();
      return;
    }

    final confirmed = await showConfirmationDialog(
      context,
      icon: Icons.add_circle_outline,
      title: 'Start a new game?',
      message: 'Your current game will be kept in Past games. Continue?',
      cancelKey: 'new-game-cancel',
      confirmKey: 'new-game-confirm',
      confirmLabel: 'Start new game',
    );
    if (confirmed && mounted) {
      _openNewGame();
    }
  }

  void _openNewGame() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => NewGameScreen(
          storage: widget.storage,
          recentPlayerNames: _recentPlayerNames,
        ),
      ),
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (context) => const SettingsScreen()),
    );
  }

  void _openStatistics() {
    final storage = widget.storage;
    if (storage == null) {
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => StatisticsScreen(storage: storage),
      ),
    );
  }

  void _resumeCurrent() {
    final current = _library?.currentGame;
    if (current == null) {
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => ScoringScreen(
          game: current.game,
          session: current,
          storage: widget.storage,
        ),
      ),
    );
  }

  Future<void> _viewPastGame(GameSession session) async {
    if (!session.isComplete) {
      final storage = widget.storage;
      if (storage != null) {
        try {
          // Replace the active game while preserving it in Past games.
          await storage.startNewGame(session);
        } catch (_) {
          _showMessage('Could not resume the past game.');
          return;
        }
      }
      if (!mounted) {
        return;
      }
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => ScoringScreen(
            game: session.game,
            session: session,
            storage: storage,
          ),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => ResultsScreen(
          game: session.game,
          session: session,
          storage: widget.storage,
          backLabel: 'Back to History',
          shareTextHandler: widget.shareTextHandler,
        ),
      ),
    );
  }

  Future<void> _confirmDelete(GameSession session) async {
    final storage = widget.storage;
    if (storage == null) {
      return;
    }
    final confirmed = await showConfirmationDialog(
      context,
      icon: Icons.delete_outline,
      title: 'Delete past game?',
      message: 'This action cannot be undone.',
      cancelKey: 'delete-cancel',
      confirmKey: 'delete-confirm',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) {
      return;
    }
    try {
      await storage.deletePastGame(session.id);
    } catch (_) {
      _showMessage('Could not delete the past game.');
      return;
    }
    if (mounted) {
      await _loadLibrary();
      _showMessage('Game deleted.');
    }
  }

  Future<void> _confirmReset() async {
    final storage = widget.storage;
    if (storage == null) {
      return;
    }
    final confirmed = await showConfirmationDialog(
      context,
      icon: Icons.restart_alt,
      title: 'Reset saved games?',
      message:
          'Your saved games could not be read. Resetting lets you start over; '
          'the unreadable data is kept as a backup on this device.',
      cancelKey: 'reset-cancel',
      confirmKey: 'reset-confirm',
      confirmLabel: 'Reset',
      destructive: true,
    );
    if (!confirmed || !mounted) {
      return;
    }
    try {
      await storage.resetLibrary();
    } catch (_) {
      _showMessage('Could not reset saved games.');
      return;
    }
    await _loadLibrary();
  }

  String _formatTimestamp(DateTime value) {
    final localizations = MaterialLocalizations.of(context);
    final date = value.toLocal();
    return '${localizations.formatMediumDate(date)} · '
        '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(date))}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final library = widget.storage == null ? null : _library;
    final showSavedState =
        widget.storage != null &&
        !_isLoading &&
        _loadError == null &&
        library != null;
    final current = showSavedState ? library.currentGame : null;
    final pastGames = showSavedState
        ? library.pastGames
        : const <GameSession>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text(appName),
        actions: [
          if (widget.storage != null)
            IconButton(
              key: const ValueKey('open-statistics'),
              tooltip: 'Statistics',
              icon: const Icon(Icons.insights_outlined),
              onPressed: _openStatistics,
            ),
          IconButton(
            key: const ValueKey('open-settings'),
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: _openSettings,
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _HeroCard(),
                  const SizedBox(height: 16),
                  if (widget.storage != null && _isLoading) ...[
                    const SizedBox(height: 8),
                    const Center(child: CircularProgressIndicator()),
                    const SizedBox(height: 8),
                    const Text(
                      'Loading saved games…',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (_loadError != null) ...[
                    _LoadErrorCard(
                      message: _loadError!,
                      onRetry: _loadLibrary,
                      onReset: _confirmReset,
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (current != null) ...[
                    _CurrentGameCard(
                      session: current,
                      timestamp: _formatTimestamp(current.updatedAt),
                      onResume: _resumeCurrent,
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (current == null)
                    FilledButton.icon(
                      key: const ValueKey('new-game'),
                      onPressed: _canStartNew ? _onNewGame : null,
                      icon: const Icon(Icons.add),
                      label: const Text('New game'),
                    )
                  else
                    FilledButton.tonalIcon(
                      key: const ValueKey('new-game'),
                      onPressed: _canStartNew ? _onNewGame : null,
                      icon: const Icon(Icons.add),
                      label: const Text('New game'),
                    ),
                  if (showSavedState && current == null && pastGames.isEmpty)
                    const _EmptyState(),
                  if (pastGames.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Past games',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          '${pastGames.length}',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    for (final session in pastGames) ...[
                      _PastGameTile(
                        session: session,
                        timestamp: _formatTimestamp(session.updatedAt),
                        onOpen: () => _viewPastGame(session),
                        onDelete: () => _confirmDelete(session),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton.icon(
                key: const ValueKey('about-link'),
                onPressed: () => showAppAboutDialog(context),
                icon: const Icon(Icons.info_outline, size: 18),
                label: const Text('About'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(28)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primaryContainer, scheme.tertiaryContainer],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.all(Radius.circular(16)),
              child: Image.asset(
                appIconAsset,
                width: 64,
                height: 64,
                excludeFromSemantics: true,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ready to play?',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'A simple, offline tool for tracking Wizard scores.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final VoidCallback onReset;

  const _LoadErrorCard({
    required this.message,
    required this.onRetry,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.error_outline, color: scheme.onErrorContainer),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    message,
                    style: TextStyle(color: scheme.onErrorContainer),
                  ),
                ),
              ],
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    key: const ValueKey('reset-saved-data'),
                    onPressed: onReset,
                    child: const Text('Reset saved data'),
                  ),
                  TextButton(onPressed: onRetry, child: const Text('Retry')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Column(
        children: [
          Icon(
            Icons.style_outlined,
            size: 56,
            color: theme.colorScheme.outline,
          ),
          const SizedBox(height: 12),
          Text(
            'No saved games yet. Start a new game to begin.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _CurrentGameCard extends StatelessWidget {
  final GameSession session;
  final String timestamp;
  final VoidCallback onResume;

  const _CurrentGameCard({
    required this.session,
    required this.timestamp,
    required this.onResume,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final game = session.game;
    final names = game.players.map((player) => player.name).toList();
    final committedRounds = completedRoundCount(game);
    final standings = calculateStandingsForGame(game);
    final leaders = winnersOf(standings);
    final leaderText = committedRounds == 0 || leaders.isEmpty
        ? null
        : '${leaders.length == 1 ? 'Leader' : 'Leaders'}: '
              '${leaders.map((entry) => entry.player.name).join(', ')} · '
              '${leaders.first.score} points';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.play_circle_outline, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Current game',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  timestamp,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                PlayerAvatarStack(names: names),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    names.join(', '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${game.players.length} players · Round '
              '${game.currentRound + 1} of ${game.rounds.length}',
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: const BorderRadius.all(Radius.circular(4)),
              child: LinearProgressIndicator(
                value: committedRounds / game.rounds.length,
                minHeight: 6,
              ),
            ),
            if (leaderText != null) ...[
              const SizedBox(height: 8),
              Text(
                leaderText,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const ValueKey('resume-game'),
              onPressed: onResume,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Resume game'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PastGameTile extends StatelessWidget {
  final GameSession session;
  final String timestamp;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  const _PastGameTile({
    required this.session,
    required this.timestamp,
    required this.onOpen,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);
    final game = session.game;
    final winners = winnersOf(calculateStandingsForGame(game));
    final winnerNames = winners.map((entry) => entry.player.name).join(', ');
    final result = !session.isComplete
        ? 'In progress · Round ${game.currentRound + 1} of ${game.rounds.length}'
        : winners.isEmpty
        ? 'No players'
        : winners.length == 1
        ? 'Winner: $winnerNames'
        : 'Joint winners: $winnerNames';

    return Card(
      child: ListTile(
        key: ValueKey('past-game-${session.id}'),
        contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 4, 4, 4),
        isThreeLine: true,
        onTap: onOpen,
        leading: CircleAvatar(
          backgroundColor: session.isComplete
              ? colors.warningContainer
              : scheme.secondaryContainer,
          foregroundColor: session.isComplete
              ? colors.onWarningContainer
              : scheme.onSecondaryContainer,
          child: Icon(
            session.isComplete
                ? Icons.emoji_events_outlined
                : Icons.hourglass_top,
          ),
        ),
        title: Text(
          game.players.map((player) => player.name).join(', '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text('$timestamp\n$result'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              key: ValueKey('view-past-${session.id}'),
              tooltip: session.isComplete
                  ? 'View past game'
                  : 'Resume past game',
              icon: session.isComplete
                  ? const Icon(Icons.visibility_outlined)
                  : const Icon(Icons.play_arrow_outlined),
              onPressed: onOpen,
            ),
            IconButton(
              key: ValueKey('delete-past-${session.id}'),
              tooltip: 'Delete past game',
              icon: const Icon(Icons.delete_outline),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}
