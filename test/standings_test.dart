import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_scorekeeper/models/player.dart';
import 'package:wizard_scorekeeper/services/standings.dart';

void main() {
  final players = [
    const Player(id: 'player-1', name: 'Zoe'),
    const Player(id: 'player-2', name: 'Alice'),
    const Player(id: 'player-3', name: 'Bob'),
  ];

  test('calculateStandings sorts scores highest first', () {
    final standings = calculateStandings(players, [10, 30, 20]);

    expect(standings.map((entry) => entry.player.name).toList(), [
      'Alice',
      'Bob',
      'Zoe',
    ]);
    expect(standings.map((entry) => entry.score).toList(), [30, 20, 10]);
  });

  test('ties are deterministic and winnersOf returns every tied player', () {
    final standings = calculateStandings(players, [10, 10, 5]);
    final winners = winnersOf(standings);

    expect(standings.map((entry) => entry.player.name).toList(), [
      'Alice',
      'Zoe',
      'Bob',
    ]);
    expect(winners.map((entry) => entry.player.name).toList(), [
      'Alice',
      'Zoe',
    ]);
    expect(winnersOf(const []), isEmpty);
  });

  test('calculateStandings rejects mismatched player and total lists', () {
    expect(() => calculateStandings(players, [1, 2]), throwsArgumentError);
  });
}
