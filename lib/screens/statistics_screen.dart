import 'package:material_ui/material_ui.dart';

import '../models/game_library.dart';
import '../services/game_storage.dart';
import '../services/statistics.dart';
import '../theme/app_colors.dart';
import '../widgets/player_avatar.dart';

/// Per-player records across every finished game.
class StatisticsScreen extends StatefulWidget {
  final GameStorage storage;

  const StatisticsScreen({super.key, required this.storage});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  late Future<GameLibrary> _library;

  @override
  void initState() {
    super.initState();
    _library = widget.storage.loadLibrary();
  }

  void _retry() {
    setState(() => _library = widget.storage.loadLibrary());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Statistics')),
      body: SafeArea(
        child: FutureBuilder<GameLibrary>(
          future: _library,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            final library = snapshot.data;
            if (snapshot.hasError || library == null) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Could not load saved games.'),
                    TextButton(onPressed: _retry, child: const Text('Retry')),
                  ],
                ),
              );
            }
            final finished = library.pastGames
                .where((session) => session.isComplete)
                .toList();
            final statistics = calculatePlayerStatistics(finished);
            if (statistics.isEmpty) {
              return const _EmptyStatistics();
            }
            return _StatisticsList(
              gamesFinished: finished.length,
              statistics: statistics,
            );
          },
        ),
      ),
    );
  }
}

class _EmptyStatistics extends StatelessWidget {
  const _EmptyStatistics();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.insights_outlined,
              size: 56,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(height: 12),
            Text(
              'Finish a game to see wins, averages and bid accuracy here.',
              key: const ValueKey('statistics-empty'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatisticsList extends StatelessWidget {
  final int gamesFinished;
  final List<PlayerStatistics> statistics;

  const _StatisticsList({
    required this.gamesFinished,
    required this.statistics,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final best = statistics.reduce(
      (first, second) => second.bestScore > first.bestScore ? second : first,
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _SummaryTile(
                        label: 'Games finished',
                        value: '$gamesFinished',
                        icon: Icons.flag_outlined,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SummaryTile(
                        label: 'Highest score',
                        value: '${best.bestScore}',
                        caption: best.name,
                        icon: Icons.emoji_events_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  'Players',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                for (var index = 0; index < statistics.length; index++) ...[
                  _PlayerStatisticsCard(
                    key: ValueKey('stats-${statistics[index].name}'),
                    rank: index + 1,
                    statistics: statistics[index],
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final String label;
  final String value;
  final String? caption;
  final IconData icon;

  const _SummaryTile({
    required this.label,
    required this.value,
    required this.icon,
    this.caption,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      color: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: scheme.onPrimaryContainer),
            const SizedBox(height: 8),
            Text(
              value,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: scheme.onPrimaryContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              caption == null ? label : '$label · $caption',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onPrimaryContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayerStatisticsCard extends StatelessWidget {
  final int rank;
  final PlayerStatistics statistics;

  const _PlayerStatisticsCard({
    super.key,
    required this.rank,
    required this.statistics,
  });

  static String _percent(double value) => '${(value * 100).round()}%';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final stats = statistics;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                PlayerAvatar(name: stats.name, colorIndex: rank - 1),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    stats.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (stats.wins > 0) ...[
                  Icon(Icons.emoji_events, size: 18, color: colors.gold),
                  const SizedBox(width: 4),
                ],
                Text(
                  '${stats.wins} ${stats.wins == 1 ? 'win' : 'wins'}',
                  style: theme.textTheme.labelLarge,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                _Metric(label: 'Games', value: '${stats.gamesPlayed}'),
                _Metric(label: 'Win rate', value: _percent(stats.winRate)),
                _Metric(
                  label: 'Average',
                  value: stats.averageScore.round().toString(),
                ),
                _Metric(label: 'Best', value: '${stats.bestScore}'),
                _Metric(label: 'Bids made', value: _percent(stats.bidAccuracy)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final String label;
  final String value;

  const _Metric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
