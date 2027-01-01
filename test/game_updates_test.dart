import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_scorekeeper/models/round_entry.dart';
import 'package:wizard_scorekeeper/services/game_setup.dart';
import 'package:wizard_scorekeeper/services/game_updates.dart';

void main() {
  group('maxTricksForRound', () {
    test('increases the card limit with the round index', () {
      expect(maxTricksForRound(0), 1);
      expect(maxTricksForRound(1), 2);
      expect(maxTricksForRound(19), 20);
    });

    test('rejects a negative round index', () {
      expect(() => maxTricksForRound(-1), throwsArgumentError);
    });
  });

  test('recordRound commits entries and recalculates totals', () {
    final game = createGame(playerNames: ['Alice', 'Bob', 'Carol']);
    final firstRound = [
      const RoundEntry(bid: 1, actual: 1, roundScore: 30),
      const RoundEntry(bid: 0, actual: 0, roundScore: 20),
      const RoundEntry(bid: 0, actual: 0, roundScore: 20),
    ];

    final updated = recordRound(game, 0, firstRound);

    expect(updated.rounds[0], firstRound);
    expect(updated.totals, [30, 20, 20]);
    expect(game.rounds[0], isEmpty);
    expect(game.totals, [0, 0, 0]);

    final secondRound = [
      const RoundEntry(bid: 2, actual: 2, roundScore: 40),
      const RoundEntry(bid: 1, actual: 0, roundScore: -10),
      const RoundEntry(bid: 1, actual: 0, roundScore: -10),
    ];
    final withSecondRound = recordRound(updated, 1, secondRound);

    expect(withSecondRound.totals, [70, 10, 10]);
    expect(updated.rounds[1], isEmpty);
  });

  test('editing an earlier round updates all running totals', () {
    final game = createGame(playerNames: ['Alice', 'Bob', 'Carol']);
    final updated = recordRound(game, 0, [
      const RoundEntry(bid: 1, actual: 1, roundScore: 30),
      const RoundEntry(bid: 0, actual: 0, roundScore: 20),
      const RoundEntry(bid: 0, actual: 0, roundScore: 20),
    ]);
    final withSecondRound = recordRound(updated, 1, [
      const RoundEntry(bid: 2, actual: 2, roundScore: 40),
      const RoundEntry(bid: 1, actual: 0, roundScore: -10),
      const RoundEntry(bid: 1, actual: 0, roundScore: -10),
    ]);

    final edited = recordRound(withSecondRound, 0, [
      const RoundEntry(bid: 0, actual: 0, roundScore: 20),
      const RoundEntry(bid: 0, actual: 0, roundScore: 20),
      const RoundEntry(bid: 1, actual: 1, roundScore: 30),
    ]);

    expect(edited.totals, [60, 10, 20]);
    expect(withSecondRound.totals, [70, 10, 10]);
  });

  test('moveToRound rotates the dealer in both directions', () {
    final game = createGame(
      playerNames: ['Alice', 'Bob', 'Carol'],
      dealerIndex: 2,
    );

    final secondRound = moveToRound(game, 1);
    final thirdRound = moveToRound(secondRound, 2);
    final backToFirst = moveToRound(secondRound, 0);

    expect(secondRound.currentRound, 1);
    expect(secondRound.dealerIndex, 0);
    expect(thirdRound.dealerIndex, 1);
    expect(backToFirst.currentRound, 0);
    expect(backToFirst.dealerIndex, 2);
  });

  test('recordRound rejects invalid rounds and incomplete entry lists', () {
    final game = createGame(playerNames: ['Alice', 'Bob', 'Carol']);
    const entries = [RoundEntry(bid: 0, actual: 0, roundScore: 20)];

    expect(() => recordRound(game, 0, entries), throwsArgumentError);
    expect(() => recordRound(game, 20, game.rounds[0]), throwsArgumentError);
  });

  test('recordRound rejects actual tricks that do not add up', () {
    final game = createGame(playerNames: ['Alice', 'Bob', 'Carol']);
    const entries = [
      RoundEntry(bid: 0, actual: 0, roundScore: 20),
      RoundEntry(bid: 0, actual: 0, roundScore: 20),
      RoundEntry(bid: 0, actual: 0, roundScore: 20),
    ];

    expect(() => recordRound(game, 0, entries), throwsArgumentError);
  });

  test('clearRound removes a commit and recalculates totals', () {
    final game = recordRound(
      createGame(playerNames: ['Alice', 'Bob', 'Carol']),
      0,
      const [
        RoundEntry(bid: 1, actual: 1, roundScore: 30),
        RoundEntry(bid: 0, actual: 0, roundScore: 20),
        RoundEntry(bid: 0, actual: 0, roundScore: 20),
      ],
    );

    final cleared = clearRound(game, 0);

    expect(cleared.rounds[0], isEmpty);
    expect(cleared.totals, [0, 0, 0]);
    expect(game.totals, [30, 20, 20]);
    expect(() => clearRound(game, 99), throwsArgumentError);
  });

  test('dealerForRound follows the rotation from any position', () {
    final game = moveToRound(
      createGame(playerNames: ['Alice', 'Bob', 'Carol'], dealerIndex: 1),
      4,
    );

    expect(dealerForRound(game, 0), 1);
    expect(dealerForRound(game, 1), 2);
    expect(dealerForRound(game, 2), 0);
    expect(dealerForRound(game, 4), game.dealerIndex);
  });
}
