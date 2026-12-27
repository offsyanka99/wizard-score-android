import 'package:material_ui/material_ui.dart';

import '../models/game.dart';
import '../models/game_session.dart';
import '../services/game_storage.dart';
import '../services/result_share.dart';
import '../services/standings.dart';
import '../widgets/standings_list.dart';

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
    this.backLabel = 'Back to Scoring',
    this.shareTextHandler,
  });

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  bool _sharing = false;

  Future<void> _shareResults() async {
    if (_sharing) {
      return;
    }
    setState(() => _sharing = true);
    try {
      final session = widget.session;
      final text = ResultShare().buildText(
        widget.game,
        noEvenTotalBids: session?.noEvenTotalBids ?? false,
        trumpSuits: session?.trumpSuits ?? const <String>[],
      );
      await (widget.shareTextHandler ?? ResultShare().shareText)(text);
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

  @override
  Widget build(BuildContext context) {
    final standings = calculateStandingsForGame(widget.game);
    final winners = winnersOf(standings);
    final winnerNames = winners.map((entry) => entry.player.name).join(', ');
    final winnerText = winners.isEmpty
        ? 'No players'
        : winners.length == 1
        ? 'Winner: $winnerNames'
        : 'Joint winners: $winnerNames';

    return Scaffold(
      appBar: AppBar(title: const Text('Final Results')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Game complete',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              Text(winnerText, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 24),
              Text(
                'Final scores',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              StandingsList(standings: standings, showWinnerLabels: true),
              const SizedBox(height: 24),
              ElevatedButton(
                key: const Key('share-results'),
                onPressed: _sharing ? null : _shareResults,
                child: Text(_sharing ? 'Sharing…' : 'Share Results'),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(widget.backLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
