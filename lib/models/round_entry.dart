/// The result for one player in one round.
class RoundEntry {
  final int bid;
  final int actual;
  final int roundScore;

  const RoundEntry({
    required this.bid,
    required this.actual,
    required this.roundScore,
  });
}
