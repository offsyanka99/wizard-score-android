import '../models/round_entry.dart';

/// Calculates the score for one player's bid and actual tricks.
///
/// An exact bid scores 20 plus 10 points per actual trick. A missed bid scores
/// minus 10 points for each trick by which the bid differs from the actual.
///
/// When [maxTricks] is supplied, both values must be within that round limit.
/// Negative bids and actuals are always rejected.
int calculateRoundScore(int bid, int actual, {int? maxTricks}) {
  validateRoundEntry(bid: bid, actual: actual, maxTricks: maxTricks);

  if (bid == actual) {
    return 20 + actual * 10;
  }
  return -10 * (bid - actual).abs();
}

/// Validates a bid and actual trick count for a round.
///
/// [maxTricks] is optional so callers can enforce the limit used by their game
/// setup without hard-coding a rules variant into the scoring engine.
void validateRoundEntry({
  required int bid,
  required int actual,
  int? maxTricks,
}) {
  if (bid < 0) {
    throw ArgumentError.value(bid, 'bid', 'Must be non-negative');
  }
  if (actual < 0) {
    throw ArgumentError.value(actual, 'actual', 'Must be non-negative');
  }

  if (maxTricks == null) {
    return;
  }
  if (maxTricks < 0) {
    throw ArgumentError.value(maxTricks, 'maxTricks', 'Must be non-negative');
  }
  if (bid > maxTricks) {
    throw ArgumentError.value(
      bid,
      'bid',
      'Must not exceed maxTricks ($maxTricks)',
    );
  }
  if (actual > maxTricks) {
    throw ArgumentError.value(
      actual,
      'actual',
      'Must not exceed maxTricks ($maxTricks)',
    );
  }
}

/// Calculates a running total from a player's round entries.
int calculateRunningTotal(Iterable<RoundEntry> entries) {
  var total = 0;
  for (final entry in entries) {
    total += entry.roundScore;
  }
  return total;
}
