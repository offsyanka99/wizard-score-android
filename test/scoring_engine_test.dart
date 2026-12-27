import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_scorekeeper/models/round_entry.dart';
import 'package:wizard_scorekeeper/services/scoring_engine.dart';

void main() {
  group('calculateRoundScore', () {
    test('exact bid scores 20 plus 10 per actual trick', () {
      expect(calculateRoundScore(2, 2), 40);
      expect(calculateRoundScore(0, 0), 20);
    });

    test('over bid is penalized by the difference', () {
      expect(calculateRoundScore(3, 2), -10);
      expect(calculateRoundScore(4, 2), -20);
    });

    test('under bid is penalized by the difference', () {
      expect(calculateRoundScore(1, 2), -10);
      expect(calculateRoundScore(0, 2), -20);
    });

    test('zero bid can be exact or missed', () {
      expect(calculateRoundScore(0, 0), 20);
      expect(calculateRoundScore(0, 1), -10);
    });

    test('optional round limit is enforced', () {
      expect(calculateRoundScore(10, 10, maxTricks: 10), 120);
      expect(
        () => calculateRoundScore(11, 10, maxTricks: 10),
        throwsArgumentError,
      );
      expect(
        () => calculateRoundScore(10, 11, maxTricks: 10),
        throwsArgumentError,
      );
    });
  });

  test('running total sums round scores', () {
    const entries = <RoundEntry>[
      RoundEntry(bid: 2, actual: 2, roundScore: 40),
      RoundEntry(bid: 3, actual: 2, roundScore: -10),
      RoundEntry(bid: 0, actual: 0, roundScore: 20),
    ];

    expect(calculateRunningTotal(entries), 50);
    expect(calculateRunningTotal(const <RoundEntry>[]), 0);
  });

  group('validateRoundEntry', () {
    test('rejects negative bids and actuals', () {
      expect(() => validateRoundEntry(bid: -1, actual: 0), throwsArgumentError);
      expect(() => validateRoundEntry(bid: 0, actual: -1), throwsArgumentError);
    });

    test('rejects a negative round limit', () {
      expect(
        () => validateRoundEntry(bid: 0, actual: 0, maxTricks: -1),
        throwsArgumentError,
      );
    });

    test('accepts values within the round limit', () {
      validateRoundEntry(bid: 2, actual: 3, maxTricks: 10);
    });
  });
}
