import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wizard_scorekeeper/models/game.dart';
import 'package:wizard_scorekeeper/models/round_entry.dart';
import 'package:wizard_scorekeeper/screens/results_screen.dart';
import 'package:wizard_scorekeeper/screens/score_sheet_screen.dart';
import 'package:wizard_scorekeeper/screens/scoring_screen.dart';
import 'package:wizard_scorekeeper/services/game_setup.dart';
import 'package:wizard_scorekeeper/widgets/standings_list.dart';

import 'test_helpers.dart';

Future<void> _pumpScoring(
  WidgetTester tester,
  Game game, {
  FakeWakeLock? wakeLock,
}) async {
  await pumpScreen(tester, ScoringScreen(game: game), wakeLock: wakeLock);
}

Future<void> _enterRound(
  WidgetTester tester,
  int roundIndex,
  List<List<int>> values,
) async {
  for (var playerIndex = 0; playerIndex < values.length; playerIndex++) {
    final playerId = 'player-${playerIndex + 1}';
    await enterField(
      tester,
      find.byKey(ValueKey('bid-$roundIndex-$playerId')),
      '${values[playerIndex][0]}',
    );
    await enterField(
      tester,
      find.byKey(ValueKey('actual-$roundIndex-$playerId')),
      '${values[playerIndex][1]}',
    );
  }
}

Game _shortGame(int roundCount) {
  final base = createGame(playerNames: ['Alice', 'Bob', 'Carol']);
  return Game(
    players: base.players,
    rounds: List.generate(roundCount, (_) => <RoundEntry>[]),
    currentRound: 0,
    dealerIndex: 0,
    totals: List<int>.filled(3, 0),
  );
}

void main() {
  testWidgets('round inputs update scores and standings live', (
    WidgetTester tester,
  ) async {
    final game = createGame(playerNames: ['Alice', 'Bob', 'Carol']);
    await _pumpScoring(tester, game);

    expect(find.byType(TextFormField), findsNWidgets(6));
    expect(find.text('Round 1 of 20'), findsOneWidget);
    expect(find.text('Dealer: Alice'), findsOneWidget);
    expect(find.text('1 card each'), findsOneWidget);

    await _enterRound(tester, 0, [
      [1, 1],
      [0, 0],
      [0, 0],
    ]);

    expect(textOf(tester, 'round-score-0-player-1'), '+30');
    expect(textOf(tester, 'running-total-0-player-1'), 'Total 30');
    final roundScoreRect = tester.getRect(
      find.byKey(const ValueKey('round-score-0-player-1')),
    );
    final runningTotalRect = tester.getRect(
      find.byKey(const ValueKey('running-total-0-player-1')),
    );
    expect(
      roundScoreRect.center.dy,
      moreOrLessEquals(runningTotalRect.center.dy, epsilon: 1),
    );
    expect(roundScoreRect.right, lessThan(runningTotalRect.left));
    final standings = tester.widget<StandingsList>(find.byType(StandingsList));
    expect(standings.standings.map((entry) => entry.player.name).toList(), [
      'Alice',
      'Bob',
      'Carol',
    ]);
    expect(standings.standings.map((entry) => entry.score).toList(), [
      30,
      20,
      20,
    ]);

    await enterField(
      tester,
      find.byKey(const ValueKey('actual-0-player-1')),
      '0',
    );

    expect(textOf(tester, 'round-score-0-player-1'), '-10');
    final updatedStandings = tester.widget<StandingsList>(
      find.byType(StandingsList),
    );
    expect(updatedStandings.standings.map((entry) => entry.score).toList(), [
      20,
      20,
      -10,
    ]);
  });

  testWidgets('stepper buttons enter values without the keyboard', (
    WidgetTester tester,
  ) async {
    final game = createGame(playerNames: ['Alice', 'Bob', 'Carol']);
    await _pumpScoring(tester, game);

    final increaseBid = find.byTooltip("Increase Alice's bid");
    await tester.ensureVisible(increaseBid);
    await tester.tap(increaseBid);
    await tester.pump();
    final bidField = tester.widget<TextFormField>(
      find.byKey(const ValueKey('bid-0-player-1')),
    );
    expect(bidField.controller?.text, '1');

    // The card limit caps the stepper in round 1.
    await tester.tap(increaseBid);
    await tester.pump();
    expect(bidField.controller?.text, '1');

    final decreaseTricks = find.byTooltip("Decrease Alice's tricks");
    await tester.tap(decreaseTricks);
    await tester.pump();
    final tricksField = tester.widget<TextFormField>(
      find.byKey(const ValueKey('actual-0-player-1')),
    );
    expect(tricksField.controller?.text, '0');
    expect(textOf(tester, 'round-score-0-player-1'), '-10');
    expect(textOf(tester, 'bid-summary'), startsWith('Bids 1/1'));
  });

  testWidgets('header summarizes bids against the cards dealt', (
    WidgetTester tester,
  ) async {
    await _pumpScoring(tester, _shortGame(3));
    await _enterRound(tester, 0, [
      [1, 1],
      [1, 0],
      [0, 0],
    ]);

    expect(textOf(tester, 'bid-summary'), 'Bids 2/1 · over by 1');
    expect(textOf(tester, 'trick-summary'), 'Tricks 1/1');
  });

  testWidgets('round header stays fixed while the form scrolls', (
    WidgetTester tester,
  ) async {
    final game = createGame(
      playerNames: List.generate(6, (index) => 'Player ${index + 1}'),
    );
    await _pumpScoring(tester, game);

    final roundHeader = find.byKey(const ValueKey('round-header'));
    final dealerHeader = find.byKey(const ValueKey('dealer'));
    final cardsLabel = find.text('1 card each');
    final playerScore = find.byKey(const ValueKey('running-total-0-player-1'));
    final initialRoundRect = tester.getRect(roundHeader);
    final initialDealerRect = tester.getRect(dealerHeader);
    final initialCardsRect = tester.getRect(cardsLabel);
    final initialPlayerScoreRect = tester.getRect(playerScore);
    final scaffoldRect = tester.getRect(find.byType(Scaffold));

    await tester.drag(
      find.byKey(const ValueKey('round-content-scroll')),
      const Offset(0, -1000),
    );

    await tester.pumpAndSettle();

    expect(tester.getRect(roundHeader).top, initialRoundRect.top);
    expect(tester.getRect(dealerHeader).top, initialDealerRect.top);
    expect(tester.getRect(cardsLabel).top, initialCardsRect.top);
    expect(
      tester.getRect(playerScore).top,
      lessThan(initialPlayerScoreRect.top),
    );
    expect(
      tester.getRect(roundHeader).top,
      greaterThanOrEqualTo(scaffoldRect.top),
    );
    expect(
      tester.getRect(roundHeader).bottom,
      lessThanOrEqualTo(scaffoldRect.bottom),
    );
  });

  testWidgets('round actions stay pinned at the bottom of the screen', (
    WidgetTester tester,
  ) async {
    final game = createGame(
      playerNames: List.generate(6, (index) => 'Player ${index + 1}'),
    );
    await _pumpScoring(tester, game);

    final nextButton = find.byKey(const ValueKey('next-round'));
    final before = tester.getRect(nextButton);
    await tester.drag(
      find.byKey(const ValueKey('round-content-scroll')),
      const Offset(0, -1000),
    );
    await tester.pumpAndSettle();

    expect(tester.getRect(nextButton), before);
    final scaffoldRect = tester.getRect(find.byType(Scaffold));
    expect(scaffoldRect.bottom - before.bottom, lessThan(40));
  });

  testWidgets('bid and tricks inputs use compact height', (
    WidgetTester tester,
  ) async {
    final game = createGame(playerNames: ['Alice', 'Bob', 'Carol']);
    await _pumpScoring(tester, game);

    for (final fieldKey in ['bid-0-player-1', 'actual-0-player-1']) {
      final input = find.descendant(
        of: find.byKey(ValueKey(fieldKey)),
        matching: find.byType(TextField),
      );
      expect(tester.getSize(input).height, 48.0);
    }
  });

  testWidgets('inputs only accept digits', (WidgetTester tester) async {
    final game = createGame(playerNames: ['Alice', 'Bob', 'Carol']);
    await _pumpScoring(tester, game);

    final bidField = find.byKey(const ValueKey('bid-0-player-1'));
    await enterField(tester, bidField, '-1.5');

    expect(tester.widget<TextFormField>(bidField).controller?.text, '15');
  });

  testWidgets('six players each get bid and tricks inputs', (
    WidgetTester tester,
  ) async {
    final game = createGame(
      playerNames: List.generate(6, (index) => 'Player ${index + 1}'),
    );
    await _pumpScoring(tester, game);

    expect(find.byType(TextFormField), findsNWidgets(12));
    expect(find.text('Round 1 of 10'), findsOneWidget);
  });

  testWidgets('next round is blocked until every entry is complete', (
    WidgetTester tester,
  ) async {
    final game = createGame(playerNames: ['Alice', 'Bob', 'Carol']);
    await _pumpScoring(tester, game);

    await tapKey(tester, 'next-round');

    expect(find.text('Round 1 of 20'), findsOneWidget);
    expect(find.text('Round 2 of 20'), findsNothing);
    expect(find.byKey(const ValueKey('incomplete-warning')), findsOneWidget);
    expect(find.text('Required'), findsNWidgets(6));
  });

  testWidgets('round values outside the card limit are rejected', (
    WidgetTester tester,
  ) async {
    final game = createGame(playerNames: ['Alice', 'Bob', 'Carol']);
    await _pumpScoring(tester, game);

    await _enterRound(tester, 0, [
      [2, 2],
      [0, 0],
      [0, 0],
    ]);
    await tapKey(tester, 'next-round');

    expect(find.text('Round 1 of 20'), findsOneWidget);
    expect(find.text('Max 1'), findsNWidgets(2));
  });

  testWidgets('next round rejects tricks that do not add up', (
    WidgetTester tester,
  ) async {
    final game = createGame(playerNames: ['Alice', 'Bob', 'Carol']);
    await _pumpScoring(tester, game);
    await _enterRound(tester, 0, [
      [0, 0],
      [0, 0],
      [0, 0],
    ]);

    await tapKey(tester, 'next-round');

    expect(find.byKey(const ValueKey('actual-total-warning')), findsOneWidget);
    expect(find.text('Round 1 of 20'), findsOneWidget);

    await enterField(
      tester,
      find.byKey(const ValueKey('actual-0-player-1')),
      '1',
    );
    expect(find.byKey(const ValueKey('actual-total-warning')), findsNothing);
    await tapKey(tester, 'next-round');
    expect(find.text('Round 2 of 20'), findsOneWidget);
  });

  testWidgets('running totals stop at the visible round', (
    WidgetTester tester,
  ) async {
    final game = createGame(playerNames: ['Alice', 'Bob', 'Carol']);
    await _pumpScoring(tester, game);
    await _enterRound(tester, 0, [
      [1, 1],
      [0, 0],
      [0, 0],
    ]);
    await tapKey(tester, 'next-round');
    await _enterRound(tester, 1, [
      [2, 2],
      [1, 0],
      [1, 0],
    ]);
    await tapKey(tester, 'previous-round');

    expect(find.text('Total 30'), findsOneWidget);
    expect(find.text('Total 20'), findsNWidgets(2));
    final standings = tester.widget<StandingsList>(find.byType(StandingsList));
    expect(standings.standings.map((entry) => entry.score).toList(), [
      70,
      10,
      10,
    ]);
  });

  testWidgets('previous round can be edited and dealer rotates', (
    WidgetTester tester,
  ) async {
    final game = createGame(playerNames: ['Alice', 'Bob', 'Carol']);
    await _pumpScoring(tester, game);
    await _enterRound(tester, 0, [
      [1, 1],
      [0, 0],
      [0, 0],
    ]);

    await tapKey(tester, 'next-round');
    expect(find.text('Round 2 of 20'), findsOneWidget);
    expect(find.text('Dealer: Bob'), findsOneWidget);
    expect(find.text('2 cards each'), findsOneWidget);

    await tapKey(tester, 'previous-round');
    expect(find.text('Round 1 of 20'), findsOneWidget);
    expect(find.text('Dealer: Alice'), findsOneWidget);
    expect(textOf(tester, 'round-score-0-player-1'), '+30');

    await _enterRound(tester, 0, [
      [1, 0],
      [1, 1],
      [0, 0],
    ]);
    expect(textOf(tester, 'round-score-0-player-1'), '-10');

    await tapKey(tester, 'next-round');
    expect(find.text('Round 2 of 20'), findsOneWidget);
    await tapKey(tester, 'previous-round');
    expect(find.text('Total -10'), findsOneWidget);
  });

  testWidgets('dealer and first bidder are marked on player cards', (
    WidgetTester tester,
  ) async {
    await _pumpScoring(tester, _shortGame(2));

    final aliceCard = find.byKey(const ValueKey('round-0-player-1'));
    final bobCard = find.byKey(const ValueKey('round-0-player-2'));
    expect(
      find.descendant(of: aliceCard, matching: find.text('Dealer')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: bobCard, matching: find.text('Bids first')),
      findsOneWidget,
    );
  });

  testWidgets('score sheet lists every round and jumps back to a round', (
    WidgetTester tester,
  ) async {
    await _pumpScoring(tester, _shortGame(3));
    await _enterRound(tester, 0, [
      [1, 1],
      [0, 0],
      [0, 0],
    ]);
    await tapKey(tester, 'next-round');
    expect(find.text('Round 2 of 3'), findsOneWidget);

    await tapKey(tester, 'open-score-sheet');
    expect(find.byType(ScoreSheetScreen), findsOneWidget);
    expect(textOf(tester, 'sheet-total-player-1'), '30');
    expect(textOf(tester, 'sheet-total-player-2'), '20');

    await tester.tap(find.byKey(const ValueKey('sheet-round-0')));
    await tester.pumpAndSettle();

    expect(find.byType(ScoreSheetScreen), findsNothing);
    expect(find.text('Round 1 of 3'), findsOneWidget);
  });

  testWidgets('score sheet cannot skip past a round that needs input', (
    WidgetTester tester,
  ) async {
    await _pumpScoring(tester, _shortGame(3));

    await tapKey(tester, 'open-score-sheet');
    await tester.tap(find.byKey(const ValueKey('sheet-round-2')));
    await tester.pumpAndSettle();

    // Round 3 is not selectable, so the sheet stays open.
    expect(find.byType(ScoreSheetScreen), findsOneWidget);
  });

  testWidgets('screen stays awake while scoring and is released on exit', (
    WidgetTester tester,
  ) async {
    final wakeLock = FakeWakeLock();
    await _pumpScoring(tester, _shortGame(2), wakeLock: wakeLock);
    expect(wakeLock.calls, [true]);

    await tester.pumpWidget(const SizedBox());
    expect(wakeLock.calls, [true, false]);
  });

  testWidgets('finishing the last round shows final scores and winner', (
    WidgetTester tester,
  ) async {
    await _pumpScoring(tester, _shortGame(1));
    await _enterRound(tester, 0, [
      [1, 1],
      [0, 0],
      [0, 0],
    ]);

    final nextLabel = find.descendant(
      of: find.byKey(const ValueKey('next-round')),
      matching: find.text('Finish game'),
    );
    expect(nextLabel, findsOneWidget);
    await tapKey(tester, 'next-round');

    expect(find.byType(ResultsScreen), findsOneWidget);
    expect(find.byType(ScoringScreen), findsNothing);
    expect(find.text('Game complete'), findsOneWidget);
    expect(find.text('Winner: Alice'), findsOneWidget);
    expect(find.text('Final scores'), findsOneWidget);
    expect(find.text('30 points'), findsOneWidget);
    expect(find.text('20 points'), findsNWidgets(2));
    expect(find.text('Winner'), findsOneWidget);
    expect(find.text('1 of 1 bids made'), findsNWidgets(3));
  });
}
