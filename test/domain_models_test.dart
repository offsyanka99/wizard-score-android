import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_scorekeeper/models/game.dart';
import 'package:wizard_scorekeeper/models/player.dart';
import 'package:wizard_scorekeeper/models/round_entry.dart';

void main() {
  test('Player construction stores id and name', () {
    const player = Player(id: 'player-1', name: 'Alice');

    expect(player.id, 'player-1');
    expect(player.name, 'Alice');
  });

  test('RoundEntry construction stores bid, actual, and score', () {
    const entry = RoundEntry(bid: 2, actual: 1, roundScore: -10);

    expect(entry.bid, 2);
    expect(entry.actual, 1);
    expect(entry.roundScore, -10);
  });

  test('Game construction stores state and protects collections', () {
    final players = [
      const Player(id: 'player-1', name: 'Alice'),
      const Player(id: 'player-2', name: 'Bob'),
    ];
    final rounds = [
      [
        const RoundEntry(bid: 1, actual: 1, roundScore: 30),
        const RoundEntry(bid: 0, actual: 1, roundScore: -10),
      ],
    ];
    final totals = [30, -10];

    final game = Game(
      players: players,
      rounds: rounds,
      currentRound: 0,
      dealerIndex: 1,
      totals: totals,
    );

    expect(game.players, players);
    expect(game.rounds, rounds);
    expect(game.currentRound, 0);
    expect(game.dealerIndex, 1);
    expect(game.totals, totals);
    expect(
      () => game.players.add(const Player(id: 'player-3', name: 'Carol')),
      throwsUnsupportedError,
    );
    expect(
      () => game.rounds.single.add(
        const RoundEntry(bid: 0, actual: 0, roundScore: 20),
      ),
      throwsUnsupportedError,
    );
    expect(() => game.totals[0] = 100, throwsUnsupportedError);
  });
}
