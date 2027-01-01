import '../models/game.dart';
import '../models/player.dart';
import '../models/player_score.dart';

/// Sorts players by score, highest first, with deterministic tie ordering.
List<PlayerScore> calculateStandings(List<Player> players, List<int> totals) {
  if (players.length != totals.length) {
    throw ArgumentError('Players and totals must have the same length');
  }

  final standings = List.generate(
    players.length,
    (index) => PlayerScore(player: players[index], score: totals[index]),
  );
  standings.sort((first, second) {
    final byScore = second.score.compareTo(first.score);
    if (byScore != 0) {
      return byScore;
    }
    final byName = first.player.name.compareTo(second.player.name);
    if (byName != 0) {
      return byName;
    }
    return first.player.id.compareTo(second.player.id);
  });
  return List.unmodifiable(standings);
}

/// Sorts the standings stored in a [Game].
List<PlayerScore> calculateStandingsForGame(Game game) {
  return calculateStandings(game.players, game.totals);
}

/// Returns every player tied for the highest score.
List<PlayerScore> winnersOf(List<PlayerScore> standings) {
  if (standings.isEmpty) {
    return const <PlayerScore>[];
  }

  var highestScore = standings.first.score;
  for (final entry in standings.skip(1)) {
    if (entry.score > highestScore) {
      highestScore = entry.score;
    }
  }
  return List.unmodifiable(
    standings.where((entry) => entry.score == highestScore),
  );
}

/// Returns standard competition ranks ("1224") for sorted [standings], so
/// tied players share a place.
List<int> competitionRanks(List<PlayerScore> standings) {
  final ranks = <int>[];
  for (var index = 0; index < standings.length; index++) {
    if (index > 0 && standings[index].score == standings[index - 1].score) {
      ranks.add(ranks[index - 1]);
    } else {
      ranks.add(index + 1);
    }
  }
  return List.unmodifiable(ranks);
}
