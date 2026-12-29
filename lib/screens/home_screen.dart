import 'package:material_ui/material_ui.dart';

import '../models/game_library.dart';
import '../models/game_session.dart';
import '../services/game_storage.dart';
import '../services/result_share.dart';
import '../services/standings.dart';
import 'new_game_screen.dart';
import 'results_screen.dart';
import 'scoring_screen.dart';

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
  String? _error;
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
        _error = null;
      });
    }
    try {
      final library = await storage.loadLibrary();
      if (mounted) {
        setState(() {
          _library = library;
          _isLoading = false;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Could not load saved games.';
          _isLoading = false;
        });
      }
    }
  }

  bool get _canStartNew {
    return widget.storage == null ||
        (_library != null && !_isLoading && _error == null);
  }

  Widget _confirmationDialog(
    BuildContext dialogContext, {
    required String title,
    required String message,
    required String cancelKey,
    required String confirmKey,
    required String confirmLabel,
  }) {
    return Dialog(
      constraints: const BoxConstraints(maxWidth: 360),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: Theme.of(dialogContext).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            Text(message),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      key: ValueKey(cancelKey),
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                      child: const Text('Cancel'),
                    ),
                  ),
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: ElevatedButton(
                      key: ValueKey(confirmKey),
                      onPressed: () => Navigator.of(dialogContext).pop(true),
                      child: Text(confirmLabel),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onNewGame() async {
    final current = _library?.currentGame;
    if (current == null) {
      _openNewGame();
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => _confirmationDialog(
        dialogContext,
        title: 'Start a new game?',
        message: 'Your current game will be kept in Past games. Continue?',
        cancelKey: 'new-game-cancel',
        confirmKey: 'new-game-confirm',
        confirmLabel: 'Start New Game',
      ),
    );
    if (confirmed == true && mounted) {
      _openNewGame();
    }
  }

  void _openNewGame() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => NewGameScreen(storage: widget.storage),
      ),
    );
  }

  void _showAbout() {
    showAboutDialog(
      context: context,
      applicationName: 'Wizard Scorekeeper',
      applicationIcon: Image.asset(
        'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png',
        key: const ValueKey('about-app-icon'),
        width: 48,
        height: 48,
      ),
      applicationVersion: '1.1.2',
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Text(
            'Contact: hummersoft@mailbox.org',
            key: const ValueKey('about-contact'),
          ),
        ),
      ],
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
          if (mounted) {
            setState(() => _error = 'Could not resume the past game.');
          }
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => _confirmationDialog(
        dialogContext,
        title: 'Delete past game?',
        message: 'This action cannot be undone.',
        cancelKey: 'delete-cancel',
        confirmKey: 'delete-confirm',
        confirmLabel: 'Delete',
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    try {
      await storage.deletePastGame(session.id);
      if (mounted) {
        await _loadLibrary();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not delete the past game.');
      }
    }
  }

  Widget _currentGameCard(GameSession session) {
    final game = session.game;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Current game',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              '${game.players.length} players · Round '
              '${game.currentRound + 1} of ${game.rounds.length}',
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              key: const ValueKey('resume-game'),
              onPressed: _resumeCurrent,
              child: const Text('Resume Game'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pastGameTile(GameSession session) {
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

    return ListTile(
      key: ValueKey('past-game-${session.id}'),
      isThreeLine: true,
      onTap: () => _viewPastGame(session),
      title: Text(game.players.map((player) => player.name).join(', ')),
      subtitle: Text('${_formatTimestamp(session.updatedAt)}\n$result'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: ValueKey('view-past-${session.id}'),
            tooltip: session.isComplete ? 'View past game' : 'Resume past game',
            icon: session.isComplete
                ? const Icon(Icons.visibility_outlined)
                : const Icon(Icons.edit_outlined),
            onPressed: () => _viewPastGame(session),
          ),
          IconButton(
            key: ValueKey('delete-past-${session.id}'),
            tooltip: 'Delete past game',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(session),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime value) {
    final date = value.toLocal();
    String twoDigits(int number) => number.toString().padLeft(2, '0');
    return '${date.year}-${twoDigits(date.month)}-${twoDigits(date.day)} '
        '${twoDigits(date.hour)}:${twoDigits(date.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final library = widget.storage == null ? null : _library;
    final showSavedState =
        widget.storage != null &&
        !_isLoading &&
        _error == null &&
        library != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Wizard Scorekeeper')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Welcome to Wizard Scorekeeper',
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'A simple, offline tool for tracking Wizard scores.',
                    textAlign: TextAlign.center,
                  ),
                  if (widget.storage != null) ...[
                    const SizedBox(height: 24),
                    if (_isLoading) ...[
                      const Center(child: CircularProgressIndicator()),
                      const SizedBox(height: 8),
                      const Text(
                        'Loading saved games…',
                        textAlign: TextAlign.center,
                      ),
                    ],
                    if (_error != null) ...[
                      Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      TextButton(
                        onPressed: _loadLibrary,
                        child: const Text('Retry'),
                      ),
                    ],
                    if (showSavedState) ...[
                      if (library.currentGame case final current?) ...[
                        _currentGameCard(current),
                      ] else ...[
                        if (library.pastGames.isEmpty)
                          const Text(
                            'No saved games yet. Start a new game to begin.',
                            textAlign: TextAlign.center,
                          ),
                      ],
                    ],
                  ],
                  const SizedBox(height: 24),
                  ElevatedButton(
                    key: const ValueKey('new-game'),
                    onPressed: _canStartNew ? _onNewGame : null,
                    child: const Text('New Game'),
                  ),
                  if (showSavedState && library.pastGames.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text(
                      'Past games',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    ...library.pastGames.map(_pastGameTile),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                key: const ValueKey('about-link'),
                onPressed: _showAbout,
                child: const Text('About'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
