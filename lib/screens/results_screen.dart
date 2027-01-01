import 'package:material_ui/material_ui.dart';

import '../models/game.dart';
import '../models/game_session.dart';
import '../services/game_storage.dart';
import '../services/result_share.dart';
import '../services/standings.dart';
import '../services/statistics.dart';
import '../theme/app_colors.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/info_banner.dart';
import '../widgets/standings_list.dart';
import 'new_game_screen.dart';
import 'score_sheet_screen.dart';
import 'scoring_screen.dart';

/// Displays the final standings and all players tied for the win.
class ResultsScreen extends StatefulWidget {
  final Game game;
  final GameSession? session;
  final GameStorage? storage;
  final String backLabel;
  final ShareTextHandler? shareTextHandler;

  const ResultsScreen({
    super.key,
    required this.game,
    this.session,
    this.storage,
    this.backLabel = 'Done',
    this.shareTextHandler,
  });

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  bool _sharing = false;
  bool _reopening = false;

  GameSession get _session =>
      widget.session ?? GameSession.fromGame(widget.game);

  Future<void> _shareResults() async {
    if (_sharing) {
      return;
    }
    setState(() => _sharing = true);
    try {
      final session = widget.session;
      final text = const ResultShare().buildText(
        widget.game,
        noEvenTotalBids: session?.noEvenTotalBids ?? false,
        trumpSuits: session?.trumpSuits ?? const <String>[],
      );
      await (widget.shareTextHandler ?? const ResultShare().shareText)(text);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not share results.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _sharing = false);
      }
    }
  }

  void _openScoreSheet() {
    final session = _session;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => ScoreSheetScreen(
          players: widget.game.players,
          drafts: session.drafts,
          trumpSuits: session.trumpSuits,
        ),
      ),
    );
  }

  void _playAgain() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (context) => NewGameScreen(
          storage: widget.storage,
          initialPlayerNames: widget.game.players
              .map((player) => player.name)
              .toList(),
          initialNoEvenTotalBids: widget.session?.noEvenTotalBids ?? false,
        ),
      ),
      (route) => route.isFirst,
    );
  }

  Future<void> _reopenGame() async {
    final storage = widget.storage;
    final session = widget.session;
    if (storage == null || session == null || _reopening) {
      return;
    }
    final confirmed = await showConfirmationDialog(
      context,
      icon: Icons.edit_note,
      title: 'Edit scores?',
      message:
          'The game becomes your current game again so you can correct any '
          'round. Finish it again to save the new result.',
      confirmLabel: 'Edit scores',
      cancelKey: 'reopen-cancel',
      confirmKey: 'reopen-confirm',
    );
    if (!confirmed || !mounted) {
      return;
    }
    setState(() => _reopening = true);
    try {
      await storage.startNewGame(session);
    } catch (_) {
      if (mounted) {
        setState(() => _reopening = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not reopen the game.')),
        );
      }
      return;
    }
    if (!mounted) {
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (context) => ScoringScreen(
          game: session.game,
          session: session,
          storage: storage,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = AppColors.of(context);
    final game = widget.game;
    final standings = calculateStandingsForGame(game);
    final winners = winnersOf(standings);
    final winnerNames = winners.map((entry) => entry.player.name).join(', ');
    final winnerText = winners.isEmpty
        ? 'No players'
        : winners.length == 1
        ? 'Winner: $winnerNames'
        : 'Joint winners: $winnerNames';
    final exactBids = exactBidCounts(game);
    final rounds = completedRoundCount(game);
    final details = <String, String>{
      if (rounds > 0)
        for (var index = 0; index < game.players.length; index++)
          game.players[index].id: '${exactBids[index]} of $rounds bids made',
    };
    final seatIndexById = <String, int>{
      for (var index = 0; index < game.players.length; index++)
        game.players[index].id: index,
    };
    final canReopen = widget.storage != null && widget.session != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Final results'),
        actions: [
          IconButton(
            key: const ValueKey('open-score-sheet'),
            tooltip: 'Score sheet',
            icon: const Icon(Icons.table_chart_outlined),
            onPressed: _openScoreSheet,
          ),
          if (canReopen)
            IconButton(
              key: const ValueKey('reopen-game'),
              tooltip: 'Edit scores',
              icon: const Icon(Icons.edit_note),
              onPressed: _reopening ? null : _reopenGame,
            ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.all(
                          Radius.circular(28),
                        ),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            scheme.primaryContainer,
                            scheme.tertiaryContainer,
                          ],
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                        child: Column(
                          children: [
                            Icon(
                              Icons.emoji_events,
                              size: 64,
                              color: colors.gold,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Game complete',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              winnerText,
                              key: const ValueKey('winner-text'),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: scheme.onPrimaryContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${game.players.length} players · '
                              '${game.rounds.length} rounds',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Final scores',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: StandingsList(
                          standings: standings,
                          showWinnerLabels: true,
                          details: details,
                          seatIndexById: seatIndexById,
                        ),
                      ),
                    ),
                    if (widget.session?.noEvenTotalBids ?? false) ...[
                      const SizedBox(height: 16),
                      const InfoBanner(
                        message:
                            "Played with the rule: bids can't match tricks.",
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Material(
        color: scheme.surfaceContainer,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton.icon(
                      key: const Key('share-results'),
                      onPressed: _sharing ? null : _shareResults,
                      icon: const Icon(Icons.share_outlined),
                      label: Text(_sharing ? 'Sharing…' : 'Share results'),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const ValueKey('play-again'),
                            onPressed: _playAgain,
                            icon: const Icon(Icons.replay),
                            label: const Text('Play again'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton(
                            key: const ValueKey('results-back'),
                            onPressed: () => Navigator.of(context).maybePop(),
                            child: Text(widget.backLabel),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
