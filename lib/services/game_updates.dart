import '../models/game.dart';
import '../models/round_entry.dart';
import 'scoring_engine.dart';

/// Returns the number of cards dealt to each player in a round.
///
/// Wizard starts with one card per player and adds one card each round. The
/// final round for each supported player count uses the whole 60-card deck.
int maxTricksForRound(int roundIndex) {
  if (roundIndex < 0) {
    throw ArgumentError.value(roundIndex, 'roundIndex', 'Must be non-negative');
  }
  return roundIndex + 1;
}

/// Returns a new game with one round replaced by complete player entries.
///
/// All totals are recalculated so editing an earlier round also updates later
/// running totals. The input [entries] must contain one entry per player.
Game recordRound(Game game, int roundIndex, List<RoundEntry> entries) {
  _validateRoundIndex(game, roundIndex);
  if (entries.length != game.players.length) {
    throw ArgumentError.value(
      entries.length,
      'entries',
      'Must contain one entry per player',
    );
  }

  final maxTricks = maxTricksForRound(roundIndex);
  var actualTotal = 0;
  for (final entry in entries) {
    validateRoundEntry(
      bid: entry.bid,
      actual: entry.actual,
      maxTricks: maxTricks,
    );
    actualTotal += entry.actual;
  }
  if (actualTotal != maxTricks) {
    throw ArgumentError.value(
      actualTotal,
      'entries',
      'Actual tricks must add up to $maxTricks for this round',
    );
  }

  final rounds = game.rounds
      .map((round) => List<RoundEntry>.from(round))
      .toList();
  rounds[roundIndex] = List<RoundEntry>.from(entries);

  return Game(
    players: game.players,
    rounds: rounds,
    currentRound: game.currentRound,
    dealerIndex: game.dealerIndex,
    totals: calculateTotals(rounds, game.players.length),
  );
}

/// Returns a new game with one round's committed entries removed.
///
/// Used when a previously committed round is edited into an incomplete state,
/// so stored totals never disagree with what the player sees.
Game clearRound(Game game, int roundIndex) {
  _validateRoundIndex(game, roundIndex);
  final rounds = game.rounds
      .map((round) => List<RoundEntry>.from(round))
      .toList();
  rounds[roundIndex] = <RoundEntry>[];
  return Game(
    players: game.players,
    rounds: rounds,
    currentRound: game.currentRound,
    dealerIndex: game.dealerIndex,
    totals: calculateTotals(rounds, game.players.length),
  );
}

/// Returns the dealer index for any round of [game].
int dealerForRound(Game game, int roundIndex) {
  final playerCount = game.players.length;
  if (playerCount == 0) {
    throw ArgumentError('Game must have at least one player');
  }
  return (_startingDealerIndex(game) + roundIndex) % playerCount;
}

/// Returns a new game positioned at [roundIndex].
///
/// The dealer advances with the round index, starting from the dealer implied
/// by the supplied game. This makes next and previous navigation symmetric.
Game moveToRound(Game game, int roundIndex) {
  _validateRoundIndex(game, roundIndex);
  final playerCount = game.players.length;
  if (playerCount == 0) {
    throw ArgumentError('Game must have at least one player');
  }

  final startingDealer = _startingDealerIndex(game);
  return Game(
    players: game.players,
    rounds: game.rounds,
    currentRound: roundIndex,
    dealerIndex: (startingDealer + roundIndex) % playerCount,
    totals: game.totals,
  );
}

/// Calculates each player's total from index-aligned round entries.
List<int> calculateTotals(List<List<RoundEntry>> rounds, int playerCount) {
  if (playerCount < 0) {
    throw ArgumentError.value(
      playerCount,
      'playerCount',
      'Must be non-negative',
    );
  }

  final totals = List<int>.filled(playerCount, 0);
  for (final round in rounds) {
    if (round.length > playerCount) {
      throw ArgumentError.value(
        round.length,
        'round',
        'Must not contain more entries than players',
      );
    }
    for (var playerIndex = 0; playerIndex < round.length; playerIndex++) {
      totals[playerIndex] += round[playerIndex].roundScore;
    }
  }
  return totals;
}

void _validateRoundIndex(Game game, int roundIndex) {
  if (roundIndex < 0 || roundIndex >= game.rounds.length) {
    throw ArgumentError.value(
      roundIndex,
      'roundIndex',
      'Must identify a round in this game',
    );
  }
}

int _startingDealerIndex(Game game) {
  final playerCount = game.players.length;
  final remainder = (game.dealerIndex - game.currentRound) % playerCount;
  return remainder < 0 ? remainder + playerCount : remainder;
}
