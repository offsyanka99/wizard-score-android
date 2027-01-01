import 'package:flutter_test/flutter_test.dart';
import 'package:wizard_scorekeeper/models/game.dart';
import 'package:wizard_scorekeeper/models/game_session.dart';
import 'package:wizard_scorekeeper/models/player.dart';
import 'package:wizard_scorekeeper/models/round_entry.dart';
import 'package:wizard_scorekeeper/services/standings.dart';
import 'package:wizard_scorekeeper/services/statistics.dart';

RoundEntry _entry(int bid, int actual) {
  final score = bid == actual ? 20 + actual * 10 : -10 * (bid - actual).abs();
  return RoundEntry(bid: bid, actual: actual, roundScore: score);
}

GameSession _finished(
  String id,
  List<String> names,
  List<List<RoundEntry>> rounds, {
  int day = 1,
}) {
  final players = [
    for (var index = 0; index < names.length; index++)
      Player(id: 'player-${index + 1}', name: names[index]),
  ];
  final totals = List<int>.filled(players.length, 0);
  for (final round in rounds) {
    for (var index = 0; index < round.length; index++) {
      totals[index] += round[index].roundScore;
    }
  }
  return GameSession.fromGame(
    Game(
      players: players,
      rounds: rounds,
      currentRound: rounds.length - 1,
      dealerIndex: 0,
      totals: totals,
    ),
    id: id,
    updatedAt: DateTime.utc(2025, 1, day),
  );
}

void main() {
  test('exactBidCounts and completedRoundCount read committed rounds', () {
    final session = _finished(
      'a',
      ['Ann', 'Ben', 'Cat'],
      [
        [_entry(1, 1), _entry(0, 0), _entry(1, 0)],
        [_entry(0, 1), _entry(1, 1), _entry(0, 0)],
      ],
    );

    expect(exactBidCounts(session.game), [1, 2, 1]);
    expect(completedRoundCount(session.game), 2);
  });

  test('statistics aggregate wins, scores and accuracy by player name', () {
    final first = _finished(
      '1',
      ['Ann', 'Ben', 'Cat'],
      [
        [_entry(1, 1), _entry(0, 0), _entry(1, 0)],
      ],
      day: 1,
    );
    final second = _finished(
      '2',
      ['ann ', 'Ben', 'Dan'],
      [
        [_entry(0, 1), _entry(1, 1), _entry(0, 0)],
      ],
      day: 2,
    );

    final statistics = calculatePlayerStatistics([first, second]);
    final byName = {for (final stats in statistics) stats.name: stats};

    expect(statistics.first.name, 'Ben');
    expect(byName.keys, containsAll(<String>['ann', 'Ben', 'Cat', 'Dan']));
    final ann = byName['ann']!;
    expect(ann.gamesPlayed, 2);
    expect(ann.wins, 1);
    expect(ann.totalScore, 30 - 10);
    expect(ann.bestScore, 30);
    expect(ann.averageScore, 10);
    expect(ann.roundsPlayed, 2);
    expect(ann.exactBids, 1);
    expect(ann.bidAccuracy, 0.5);
    expect(byName['Ben']!.wins, 1);
    expect(byName['Cat']!.winRate, 0);
  });

  test('unfinished games are ignored', () {
    final unfinished = GameSession.fromGame(
      Game(
        players: const [
          Player(id: 'player-1', name: 'Ann'),
          Player(id: 'player-2', name: 'Ben'),
          Player(id: 'player-3', name: 'Cat'),
        ],
        rounds: [
          [_entry(1, 1), _entry(0, 0), _entry(0, 0)],
          <RoundEntry>[],
        ],
        currentRound: 1,
        dealerIndex: 0,
        totals: const [30, 20, 20],
      ),
      id: 'open',
    );

    expect(calculatePlayerStatistics([unfinished]), isEmpty);
  });

  test('competitionRanks shares places between tied players', () {
    final standings = calculateStandings(
      const [
        Player(id: 'player-1', name: 'Ann'),
        Player(id: 'player-2', name: 'Ben'),
        Player(id: 'player-3', name: 'Cat'),
        Player(id: 'player-4', name: 'Dan'),
      ],
      [50, 30, 50, 10],
    );

    expect(competitionRanks(standings), [1, 1, 3, 4]);
  });
}
