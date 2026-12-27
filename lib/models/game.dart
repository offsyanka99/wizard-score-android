import 'player.dart';
import 'round_entry.dart';

/// The state of a Wizard game.
///
/// Each inner list in [rounds] represents one round. Entries in a round, when
/// present, and the values in [totals] follow the same order as [players].
class Game {
  final List<Player> players;
  final List<List<RoundEntry>> rounds;
  final int currentRound;
  final int dealerIndex;
  final List<int> totals;

  Game({
    required List<Player> players,
    required List<List<RoundEntry>> rounds,
    required this.currentRound,
    required this.dealerIndex,
    required List<int> totals,
  }) : players = List.unmodifiable(players),
       rounds = List.unmodifiable(
         rounds.map((round) => List<RoundEntry>.unmodifiable(round)),
       ),
       totals = List.unmodifiable(totals);
}
