import '../models/game.dart';
import '../models/game_session.dart';
import 'standings.dart';

/// Aggregated results for one player across finished games.
class PlayerStatistics {
  final String name;
  final int gamesPlayed;
  final int wins;
  final int totalScore;
  final int bestScore;
  final int roundsPlayed;
  final int exactBids;

  const PlayerStatistics({
    required this.name,
    required this.gamesPlayed,
    required this.wins,
    required this.totalScore,
    required this.bestScore,
    required this.roundsPlayed,
    required this.exactBids,
  });

  double get winRate => gamesPlayed == 0 ? 0 : wins / gamesPlayed;

  double get averageScore => gamesPlayed == 0 ? 0 : totalScore / gamesPlayed;

  /// Share of rounds in which the player took exactly the tricks they bid.
  double get bidAccuracy => roundsPlayed == 0 ? 0 : exactBids / roundsPlayed;
}

/// Counts, per player, the committed rounds where the bid was made exactly.
List<int> exactBidCounts(Game game) {
  final counts = List<int>.filled(game.players.length, 0);
  for (final round in game.rounds) {
    for (
      var index = 0;
      index < round.length && index < counts.length;
      index++
    ) {
      if (round[index].bid == round[index].actual) {
        counts[index]++;
      }
    }
  }
  return counts;
}

/// Counts the rounds that have committed entries for every player.
int completedRoundCount(Game game) {
  return game.rounds
      .where((round) => round.length == game.players.length)
      .length;
}

/// Builds statistics from finished sessions, grouping players by name.
///
/// Names are matched case-insensitively so "alice" and "Alice " count as the
/// same person; the most recent spelling is displayed. Unfinished games are
/// ignored. Results are ordered by wins, win rate, then average score.
List<PlayerStatistics> calculatePlayerStatistics(
  Iterable<GameSession> sessions,
) {
  final builders = <String, _StatisticsBuilder>{};
  final finished = sessions.where((session) => session.isComplete).toList()
    ..sort((first, second) => first.updatedAt.compareTo(second.updatedAt));

  for (final session in finished) {
    final game = session.game;
    final winnerIds = winnersOf(calculateStandingsForGame(game))
        .map((entry) => entry.player.id)
        .toSet();
    final exact = exactBidCounts(game);
    final rounds = completedRoundCount(game);

    for (var index = 0; index < game.players.length; index++) {
      final player = game.players[index];
      final key = player.name.trim().toLowerCase();
      final builder = builders.putIfAbsent(key, _StatisticsBuilder.new);
      final score = game.totals[index];
      final best = builder.bestScore;
      builder
        ..name = player.name.trim()
        ..gamesPlayed += 1
        ..wins += winnerIds.contains(player.id) ? 1 : 0
        ..totalScore += score
        ..bestScore = best == null || score > best ? score : best
        ..roundsPlayed += rounds
        ..exactBids += exact[index];
    }
  }

  final statistics = builders.values.map((builder) => builder.build()).toList()
    ..sort((first, second) {
      final byWins = second.wins.compareTo(first.wins);
      if (byWins != 0) {
        return byWins;
      }
      final byRate = second.winRate.compareTo(first.winRate);
      if (byRate != 0) {
        return byRate;
      }
      final byAverage = second.averageScore.compareTo(first.averageScore);
      if (byAverage != 0) {
        return byAverage;
      }
      return first.name.toLowerCase().compareTo(second.name.toLowerCase());
    });
  return List.unmodifiable(statistics);
}

class _StatisticsBuilder {
  String name = '';
  int gamesPlayed = 0;
  int wins = 0;
  int totalScore = 0;
  int? bestScore;
  int roundsPlayed = 0;
  int exactBids = 0;

  PlayerStatistics build() {
    return PlayerStatistics(
      name: name,
      gamesPlayed: gamesPlayed,
      wins: wins,
      totalScore: totalScore,
      bestScore: bestScore ?? 0,
      roundsPlayed: roundsPlayed,
      exactBids: exactBids,
    );
  }
}
