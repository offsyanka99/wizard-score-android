import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_scorekeeper/models/round_draft.dart';
import 'package:wizard_scorekeeper/services/round_drafts.dart';

List<RoundDraft> _drafts(List<List<String>> values) {
  return values
      .map((pair) => RoundDraft(bidText: pair[0], actualText: pair[1]))
      .toList();
}

void main() {
  group('scoreForDraft', () {
    test('scores complete drafts within the card limit', () {
      expect(
        scoreForDraft(
          _drafts([
            ['1', '1'],
          ]).single,
          1,
        ),
        30,
      );
      expect(
        scoreForDraft(
          _drafts([
            ['0', '1'],
          ]).single,
          1,
        ),
        -10,
      );
    });

    test('ignores incomplete, malformed, and out-of-range drafts', () {
      expect(scoreForDraft(const RoundDraft(bidText: '1'), 1), isNull);
      expect(
        scoreForDraft(const RoundDraft(bidText: 'x', actualText: '1'), 1),
        isNull,
      );
      expect(
        scoreForDraft(const RoundDraft(bidText: '2', actualText: '0'), 1),
        isNull,
      );
    });
  });

  group('completedEntries', () {
    test('commits a valid round', () {
      final entries = completedEntries(
        _drafts([
          ['1', '1'],
          ['0', '0'],
          ['1', '0'],
        ]),
        0,
      );

      expect(entries?.map((entry) => entry.roundScore), [30, 20, -10]);
    });

    test('rejects missing values and tricks that do not add up', () {
      expect(
        completedEntries(
          _drafts([
            ['1', '1'],
            ['0', ''],
          ]),
          0,
        ),
        isNull,
      );
      expect(
        completedEntries(
          _drafts([
            ['0', '0'],
            ['0', '0'],
          ]),
          0,
        ),
        isNull,
      );
      expect(completedEntries(const <RoundDraft>[], 0), isNull);
    });
  });

  test('totalsFromDrafts counts valid values and can stop at a round', () {
    final drafts = [
      _drafts([
        ['1', '1'],
        ['0', '0'],
      ]),
      _drafts([
        ['2', '2'],
        ['1', ''],
      ]),
    ];

    expect(totalsFromDrafts(drafts, 2), [70, 20]);
    expect(totalsFromDrafts(drafts, 2, throughRound: 0), [30, 20]);
  });

  test('firstOpenRound finds the earliest round that needs input', () {
    final complete = _drafts([
      ['1', '1'],
      ['0', '0'],
    ]);
    final open = _drafts([
      ['', ''],
      ['', ''],
    ]);

    expect(firstOpenRound([complete, open, open]), 1);
    expect(firstOpenRound([open, complete]), 0);
    expect(
      firstOpenRound([
        complete,
        _drafts([
          ['1', '1'],
          ['1', '1'],
        ]),
      ]),
      1,
    );
  });

  group('RoundProgress', () {
    test('summarizes bids and tricks against the cards dealt', () {
      final progress = RoundProgress.fromDrafts(
        _drafts([
          ['2', '1'],
          ['1', '1'],
          ['', ''],
        ]),
        2,
      );

      expect(progress.maxTricks, 3);
      expect(progress.bidsEntered, 2);
      expect(progress.bidTotal, 3);
      expect(progress.trickTotal, 2);
      expect(progress.allBidsEntered, isFalse);
      expect(progress.bidsMatchTricks, isFalse);
    });

    test('flags bids that add up to the tricks available', () {
      final even = RoundProgress.fromDrafts(
        _drafts([
          ['1', ''],
          ['1', ''],
        ]),
        1,
      );
      final over = RoundProgress.fromDrafts(
        _drafts([
          ['2', ''],
          ['1', ''],
        ]),
        1,
      );

      expect(even.bidsMatchTricks, isTrue);
      expect(even.bidDifference, 0);
      expect(over.bidsMatchTricks, isFalse);
      expect(over.bidDifference, 1);
    });
  });

  test('forbiddenDealerBid applies once everyone but the dealer has bid', () {
    final drafts = _drafts([
      ['', ''],
      ['1', ''],
      ['0', ''],
    ]);

    expect(forbiddenDealerBid(drafts, 0, 1), 1);
    expect(forbiddenDealerBid(drafts, 1, 1), isNull);
    // When the others already over-bid, every dealer bid is allowed.
    expect(
      forbiddenDealerBid(
        _drafts([
          ['', ''],
          ['2', ''],
          ['1', ''],
        ]),
        0,
        1,
      ),
      isNull,
    );
  });
}
