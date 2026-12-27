import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_scorekeeper/services/game_setup.dart';

void main() {
  group('roundCountForPlayerCount', () {
    test('returns the standard game length for each player count', () {
      expect(roundCountForPlayerCount(3), 20);
      expect(roundCountForPlayerCount(4), 15);
      expect(roundCountForPlayerCount(5), 12);
      expect(roundCountForPlayerCount(6), 10);
    });

    test('rejects unsupported player counts', () {
      for (final count in [0, 2, 7]) {
        expect(() => roundCountForPlayerCount(count), throwsArgumentError);
      }
    });
  });

  test('createGame initializes every supported game length', () {
    const expectedRounds = {3: 20, 4: 15, 5: 12, 6: 10};

    expectedRounds.forEach((playerCount, roundCount) {
      final game = createGame(
        playerNames: List.generate(
          playerCount,
          (index) => 'Player ${index + 1}',
        ),
      );

      expect(game.players.length, playerCount);
      expect(game.rounds.length, roundCount);
      expect(game.totals, List<int>.filled(playerCount, 0));
      expect(game.currentRound, 0);
      expect(game.dealerIndex, 0);
    });
  });

  test('createGame trims names and uses the selected dealer', () {
    final game = createGame(
      playerNames: [' Alice ', 'Bob', 'Carol'],
      dealerIndex: 2,
    );

    expect(game.players.map((player) => player.name).toList(), [
      'Alice',
      'Bob',
      'Carol',
    ]);
    expect(game.players.map((player) => player.id).toList(), [
      'player-1',
      'player-2',
      'player-3',
    ]);
    expect(game.dealerIndex, 2);
    expect(game.rounds, hasLength(20));
    expect(game.rounds.every((round) => round.isEmpty), isTrue);
  });

  test('createGame rejects blank names and invalid player counts', () {
    expect(
      () => createGame(playerNames: ['Alice', ' ', 'Carol']),
      throwsArgumentError,
    );
    expect(
      () => createGame(playerNames: ['Alice', 'Bob']),
      throwsArgumentError,
    );
    expect(
      () =>
          createGame(playerNames: List.generate(7, (index) => 'Player $index')),
      throwsArgumentError,
    );
  });

  test('createGame rejects an invalid dealer', () {
    const names = ['Alice', 'Bob', 'Carol'];

    expect(
      () => createGame(playerNames: names, dealerIndex: -1),
      throwsArgumentError,
    );
    expect(
      () => createGame(playerNames: names, dealerIndex: 3),
      throwsArgumentError,
    );
  });
}
