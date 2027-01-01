import '../models/round_draft.dart';
import '../models/round_entry.dart';
import 'game_updates.dart';
import 'scoring_engine.dart';

/// Pure helpers that turn editable drafts into scores and committed rounds.

/// Returns the score for a draft, or null while it is incomplete or invalid.
int? scoreForDraft(RoundDraft draft, int maxTricks) {
  final bid = draft.bid;
  final actual = draft.actual;
  if (bid == null ||
      actual == null ||
      bid < 0 ||
      actual < 0 ||
      bid > maxTricks ||
      actual > maxTricks) {
    return null;
  }
  return calculateRoundScore(bid, actual, maxTricks: maxTricks);
}

/// Returns committed entries when every draft in a round is complete, within
/// the card limit, and the tricks taken add up to the cards dealt.
List<RoundEntry>? completedEntries(List<RoundDraft> drafts, int roundIndex) {
  final maxTricks = maxTricksForRound(roundIndex);
  final entries = <RoundEntry>[];
  var actualTotal = 0;
  for (final draft in drafts) {
    final score = scoreForDraft(draft, maxTricks);
    if (score == null) {
      return null;
    }
    actualTotal += draft.actual!;
    entries.add(
      RoundEntry(bid: draft.bid!, actual: draft.actual!, roundScore: score),
    );
  }
  if (drafts.isEmpty || actualTotal != maxTricks) {
    return null;
  }
  return entries;
}

/// Sums every valid draft score per player, optionally up to [throughRound].
///
/// Incomplete rounds still contribute the players whose values are valid, so
/// scores update live while a round is being entered.
List<int> totalsFromDrafts(
  List<List<RoundDraft>> drafts,
  int playerCount, {
  int? throughRound,
}) {
  final totals = List<int>.filled(playerCount, 0);
  final lastRound = throughRound ?? drafts.length - 1;
  for (var roundIndex = 0; roundIndex <= lastRound; roundIndex++) {
    final maxTricks = maxTricksForRound(roundIndex);
    final round = drafts[roundIndex];
    for (var playerIndex = 0; playerIndex < playerCount; playerIndex++) {
      if (playerIndex >= round.length) {
        break;
      }
      totals[playerIndex] += scoreForDraft(round[playerIndex], maxTricks) ?? 0;
    }
  }
  return totals;
}

/// Index of the first round that still needs input, or the last round when
/// every round is complete.
int firstOpenRound(List<List<RoundDraft>> drafts) {
  for (var roundIndex = 0; roundIndex < drafts.length; roundIndex++) {
    if (completedEntries(drafts[roundIndex], roundIndex) == null) {
      return roundIndex;
    }
  }
  return drafts.isEmpty ? 0 : drafts.length - 1;
}

/// A live summary of the bids and tricks entered for one round.
class RoundProgress {
  final int maxTricks;
  final int playerCount;
  final int bidsEntered;
  final int bidTotal;
  final int tricksEntered;
  final int trickTotal;

  const RoundProgress({
    required this.maxTricks,
    required this.playerCount,
    required this.bidsEntered,
    required this.bidTotal,
    required this.tricksEntered,
    required this.trickTotal,
  });

  factory RoundProgress.fromDrafts(List<RoundDraft> drafts, int roundIndex) {
    final maxTricks = maxTricksForRound(roundIndex);
    var bidsEntered = 0;
    var bidTotal = 0;
    var tricksEntered = 0;
    var trickTotal = 0;
    for (final draft in drafts) {
      final bid = draft.bid;
      if (bid != null && bid >= 0 && bid <= maxTricks) {
        bidsEntered++;
        bidTotal += bid;
      }
      final actual = draft.actual;
      if (actual != null && actual >= 0 && actual <= maxTricks) {
        tricksEntered++;
        trickTotal += actual;
      }
    }
    return RoundProgress(
      maxTricks: maxTricks,
      playerCount: drafts.length,
      bidsEntered: bidsEntered,
      bidTotal: bidTotal,
      tricksEntered: tricksEntered,
      trickTotal: trickTotal,
    );
  }

  bool get allBidsEntered => bidsEntered == playerCount;

  bool get allTricksEntered => tricksEntered == playerCount;

  /// Whether the "bids can't match tricks" variant is broken this round.
  bool get bidsMatchTricks => allBidsEntered && bidTotal == maxTricks;

  /// Positive when players bid for more tricks than exist, negative when fewer.
  int get bidDifference => bidTotal - maxTricks;
}

/// The bid the last bidder may not make under the "bids can't match tricks"
/// variant, or null when it does not apply yet.
///
/// In Wizard the dealer bids last, so the restriction falls on the dealer once
/// every other player has bid.
int? forbiddenDealerBid(
  List<RoundDraft> drafts,
  int dealerIndex,
  int roundIndex,
) {
  final maxTricks = maxTricksForRound(roundIndex);
  var total = 0;
  for (var index = 0; index < drafts.length; index++) {
    if (index == dealerIndex) {
      continue;
    }
    final bid = drafts[index].bid;
    if (bid == null || bid < 0 || bid > maxTricks) {
      return null;
    }
    total += bid;
  }
  final forbidden = maxTricks - total;
  return forbidden >= 0 ? forbidden : null;
}
