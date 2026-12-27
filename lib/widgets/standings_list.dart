import 'package:material_ui/material_ui.dart';

import '../models/player_score.dart';
import '../services/standings.dart';
import 'animated_score_text.dart';

/// A sorted list of player scores.
class StandingsList extends StatelessWidget {
  final List<PlayerScore> standings;
  final bool showWinnerLabels;

  const StandingsList({
    super.key,
    required this.standings,
    this.showWinnerLabels = false,
  });

  @override
  Widget build(BuildContext context) {
    if (standings.isEmpty) {
      return const Text('No scores yet.');
    }

    final winnerIds = winnersOf(standings)
        .map((entry) => entry.player.id)
        .toSet();

    return Column(
      children: List.generate(standings.length, (index) {
        final entry = standings[index];
        final isWinner =
            showWinnerLabels && winnerIds.contains(entry.player.id);
        return ListTile(
          key: ValueKey('standing-${entry.player.id}'),
          leading: Text('${index + 1}.'),
          title: Text(entry.player.name),
          subtitle: isWinner ? const Text('Winner') : null,
          trailing: AnimatedScoreText(
            '${entry.score} points',
            key: ValueKey('standing-score-${entry.player.id}'),
          ),
        );
      }),
    );
  }
}
