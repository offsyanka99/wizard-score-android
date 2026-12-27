import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wizard_scorekeeper/models/game.dart';
import 'package:wizard_scorekeeper/models/round_entry.dart';
import 'package:wizard_scorekeeper/services/game_setup.dart';
import 'package:wizard_scorekeeper/screens/results_screen.dart';
import 'package:wizard_scorekeeper/screens/scoring_screen.dart';
import 'package:wizard_scorekeeper/widgets/standings_list.dart';

Future<void> _pumpScoring(WidgetTester tester, Game game) async {
  await tester.pumpWidget(MaterialApp(home: ScoringScreen(game: game)));
}

Future<void> _enterRound(
  WidgetTester tester,
  int roundIndex,
  List<List<int>> values,
) async {
  for (var playerIndex = 0; playerIndex < values.length; playerIndex++) {
    final playerId = 'player-${playerIndex + 1}';
    final bidField = find.byKey(ValueKey('bid-$roundIndex-$playerId'));
    await tester.ensureVisible(bidField);
    await tester.enterText(bidField, '${values[playerIndex][0]}');
    await tester.pump();

    final actualField = find.byKey(ValueKey('actual-$roundIndex-$playerId'));
    await tester.ensureVisible(actualField);
    await tester.enterText(actualField, '${values[playerIndex][1]}');
    await tester.pump();
  }
}

Future<void> _tapButton(WidgetTester tester, String key) async {
  final button = find.byKey(ValueKey(key));
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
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
    expect(find.text('Cards per player: 1'), findsOneWidget);

    await _enterRound(tester, 0, [
      [1, 1],
      [0, 0],
      [0, 0],
    ]);

    expect(find.text('Round score: 30'), findsOneWidget);
    expect(find.text('Running total: 30'), findsOneWidget);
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

    final actualField = find.byKey(const ValueKey('actual-0-player-1'));
    await tester.ensureVisible(actualField);
    await tester.enterText(actualField, '0');
    await tester.pump();

    expect(find.text('Round score: -10'), findsOneWidget);
    final updatedStandings = tester.widget<StandingsList>(
      find.byType(StandingsList),
    );
    expect(updatedStandings.standings.map((entry) => entry.score).toList(), [
      20,
      20,
      -10,
    ]);
  });

  testWidgets('six players each get bid and actual inputs', (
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

    await _tapButton(tester, 'next-round');

    expect(find.text('Round 1 of 20'), findsOneWidget);
    expect(find.text('Round 2 of 20'), findsNothing);
    expect(
      find.text('Complete all bid and actual fields before continuing.'),
      findsOneWidget,
    );
    expect(find.text('Bid is required'), findsWidgets);
    expect(find.text('Actual is required'), findsWidgets);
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
    await _tapButton(tester, 'next-round');

    expect(find.text('Round 1 of 20'), findsOneWidget);
    expect(find.text('Enter a whole number from 0 to 1'), findsNWidgets(2));
  });

  testWidgets('next round rejects actual tricks that do not add up', (
    WidgetTester tester,
  ) async {
    final game = createGame(playerNames: ['Alice', 'Bob', 'Carol']);
    await _pumpScoring(tester, game);
    await _enterRound(tester, 0, [
      [0, 0],
      [0, 0],
      [0, 0],
    ]);

    await _tapButton(tester, 'next-round');

    expect(find.byKey(const ValueKey('actual-total-warning')), findsOneWidget);
    expect(find.text('Round 1 of 20'), findsOneWidget);

    final actualField = find.byKey(const ValueKey('actual-0-player-1'));
    await tester.ensureVisible(actualField);
    await tester.enterText(actualField, '1');
    await tester.pump();
    await _tapButton(tester, 'next-round');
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
    await _tapButton(tester, 'next-round');
    await _enterRound(tester, 1, [
      [2, 2],
      [1, 0],
      [1, 0],
    ]);
    await _tapButton(tester, 'previous-round');

    expect(find.text('Running total: 30'), findsOneWidget);
    expect(find.text('Running total: 20'), findsNWidgets(2));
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

    await _tapButton(tester, 'next-round');
    expect(find.text('Round 2 of 20'), findsOneWidget);
    expect(find.text('Dealer: Bob'), findsOneWidget);
    expect(find.text('Cards per player: 2'), findsOneWidget);

    await _tapButton(tester, 'previous-round');
    expect(find.text('Round 1 of 20'), findsOneWidget);
    expect(find.text('Dealer: Alice'), findsOneWidget);
    expect(find.text('Round score: 30'), findsOneWidget);

    await _enterRound(tester, 0, [
      [1, 0],
      [1, 1],
      [0, 0],
    ]);
    expect(find.text('Round score: -10'), findsOneWidget);

    await _tapButton(tester, 'next-round');
    expect(find.text('Round 2 of 20'), findsOneWidget);
    await _tapButton(tester, 'previous-round');
    expect(find.text('Running total: -10'), findsOneWidget);
  });

  testWidgets('finishing the last round shows final scores and winner', (
    WidgetTester tester,
  ) async {
    final baseGame = createGame(playerNames: ['Alice', 'Bob', 'Carol']);
    final game = Game(
      players: baseGame.players,
      rounds: List.generate(1, (_) => <RoundEntry>[]),
      currentRound: 0,
      dealerIndex: 0,
      totals: List<int>.filled(3, 0),
    );
    await _pumpScoring(tester, game);
    await _enterRound(tester, 0, [
      [1, 1],
      [0, 0],
      [0, 0],
    ]);

    await _tapButton(tester, 'next-round');

    expect(find.byType(ResultsScreen), findsOneWidget);
    expect(find.text('Game complete'), findsOneWidget);
    expect(find.text('Winner: Alice'), findsOneWidget);
    expect(find.text('Final scores'), findsOneWidget);
    expect(find.text('30 points'), findsOneWidget);
    expect(find.text('20 points'), findsNWidgets(2));
    expect(find.text('Winner'), findsOneWidget);
  });
}
