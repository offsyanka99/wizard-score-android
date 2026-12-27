import '../models/game.dart';
import '../models/player.dart';
import '../models/round_entry.dart';

const Map<int, int> _roundCountsByPlayerCount = {3: 20, 4: 15, 5: 12, 6: 10};

/// Returns the standard number of rounds for a supported player count.
int roundCountForPlayerCount(int playerCount) {
  final roundCount = _roundCountsByPlayerCount[playerCount];
  if (roundCount == null) {
    throw ArgumentError.value(
      playerCount,
      'playerCount',
      'Must be between 3 and 6',
    );
  }
  return roundCount;
}

/// Creates a new game with empty rounds and zeroed totals.
///
/// Names are trimmed, and [dealerIndex] defaults to the first player when it is
/// omitted. The player count must be between 3 and 6.
Game createGame({required List<String> playerNames, int? dealerIndex}) {
  final roundCount = roundCountForPlayerCount(playerNames.length);
  final names = playerNames.map((name) => name.trim()).toList(growable: false);

  for (var index = 0; index < names.length; index++) {
    if (names[index].isEmpty) {
      throw ArgumentError.value(
        playerNames[index],
        'playerNames[$index]',
        'Player name must not be empty',
      );
    }
  }

  final selectedDealer = dealerIndex ?? 0;
  if (selectedDealer < 0 || selectedDealer >= names.length) {
    throw ArgumentError.value(
      selectedDealer,
      'dealerIndex',
      'Must identify a player',
    );
  }

  final players = List.generate(
    names.length,
    (index) => Player(id: 'player-${index + 1}', name: names[index]),
  );

  return Game(
    players: players,
    rounds: List.generate(roundCount, (_) => <RoundEntry>[]),
    currentRound: 0,
    dealerIndex: selectedDealer,
    totals: List<int>.filled(players.length, 0),
  );
}
