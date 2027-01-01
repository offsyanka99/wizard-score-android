import 'package:material_ui/material_ui.dart';

import '../models/player_score.dart';
import '../services/standings.dart';
import '../theme/app_colors.dart';
import 'animated_score_text.dart';
import 'player_avatar.dart';

/// A sorted list of player scores with shared places for ties.
class StandingsList extends StatelessWidget {
  final List<PlayerScore> standings;
  final bool showWinnerLabels;

  /// Optional secondary text per player id, e.g. bid accuracy.
  final Map<String, String> details;

  /// Seat index per player id so avatars keep their color across screens.
  final Map<String, int> seatIndexById;

  const StandingsList({
    super.key,
    required this.standings,
    this.showWinnerLabels = false,
    this.details = const <String, String>{},
    this.seatIndexById = const <String, int>{},
  });

  @override
  Widget build(BuildContext context) {
    if (standings.isEmpty) {
      return const Text('No scores yet.');
    }

    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final ranks = competitionRanks(standings);
    final winnerIds = winnersOf(standings)
        .map((entry) => entry.player.id)
        .toSet();

    return Column(
      children: List.generate(standings.length, (index) {
        final entry = standings[index];
        final rank = ranks[index];
        final isWinner =
            showWinnerLabels && winnerIds.contains(entry.player.id);
        final detail = details[entry.player.id];
        final medalColor = showWinnerLabels
            ? switch (rank) {
                1 => colors.gold,
                2 => const Color(0xFF9E9E9E),
                3 => const Color(0xFFB87333),
                _ => null,
              }
            : null;

        return ListTile(
          key: ValueKey('standing-${entry.player.id}'),
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          leading: SizedBox(
            width: 72,
            child: Row(
              children: [
                SizedBox(
                  width: 28,
                  child: Text(
                    '$rank.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: medalColor ?? theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                PlayerAvatar(
                  name: entry.player.name,
                  colorIndex: seatIndexById[entry.player.id] ?? index,
                ),
              ],
            ),
          ),
          title: Text(
            entry.player.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: isWinner ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          subtitle: isWinner || detail != null
              ? Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (isWinner)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.emoji_events,
                            size: 16,
                            color: colors.gold,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Winner',
                            style: TextStyle(
                              color: colors.gold,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    if (detail != null) Text(detail),
                  ],
                )
              : null,
          trailing: AnimatedScoreText(
            '${entry.score} points',
            key: ValueKey('standing-score-${entry.player.id}'),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        );
      }),
    );
  }
}
