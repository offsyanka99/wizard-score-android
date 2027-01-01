import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wizard_scorekeeper/screens/new_game_screen.dart';
import 'package:wizard_scorekeeper/screens/scoring_screen.dart';

import 'test_helpers.dart';

Future<void> _fillNames(WidgetTester tester, List<String> names) async {
  final nameFields = find.byType(TextFormField);
  for (var index = 0; index < names.length; index++) {
    await enterField(tester, nameFields.at(index), names[index]);
  }
}

void main() {
  testWidgets('setup validates player names before navigation', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('New game'));
    await tester.pumpAndSettle();

    expect(find.byType(NewGameScreen), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(3));

    await tapKey(tester, 'start-game');

    expect(find.text('Enter a player name'), findsNWidgets(3));
    expect(find.byType(ScoringScreen), findsNothing);
  });

  testWidgets('setup rejects duplicate player names', (
    WidgetTester tester,
  ) async {
    await pumpScreen(tester, const NewGameScreen());
    await _fillNames(tester, ['Alice', 'Bob', ' alice ']);

    await tapKey(tester, 'start-game');

    expect(find.text('Each player needs a different name'), findsOneWidget);
    expect(find.byType(ScoringScreen), findsNothing);
  });

  testWidgets('start game navigates with an initialized game', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('New game'));
    await tester.pumpAndSettle();

    await _fillNames(tester, ['Player 1', 'Player 2', 'Player 3']);
    await tapKey(tester, 'start-game');

    expect(find.byType(ScoringScreen), findsOneWidget);
    final screen = tester.widget<ScoringScreen>(find.byType(ScoringScreen));
    expect(screen.game.players.length, 3);
    expect(screen.game.rounds.length, 20);
    expect(screen.game.players.map((player) => player.name).toList(), [
      'Player 1',
      'Player 2',
      'Player 3',
    ]);
  });

  testWidgets('player count and starting dealer shape the new game', (
    WidgetTester tester,
  ) async {
    await pumpScreen(tester, const NewGameScreen());

    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsNWidgets(5));
    expect(textOf(tester, 'game-length'), startsWith('Game length: 12 rounds'));

    await _fillNames(tester, ['Ann', 'Ben', 'Cat', 'Dan', 'Eve']);
    await tapKey(tester, 'dealer-choice-3');
    await tapKey(tester, 'start-game');

    final screen = tester.widget<ScoringScreen>(find.byType(ScoringScreen));
    expect(screen.game.players.length, 5);
    expect(screen.game.dealerIndex, 3);
    expect(find.text('Dealer: Dan'), findsOneWidget);
  });

  testWidgets('reducing the player count keeps a valid dealer', (
    WidgetTester tester,
  ) async {
    await pumpScreen(tester, const NewGameScreen());
    await tester.tap(find.text('6'));
    await tester.pumpAndSettle();
    await tapKey(tester, 'dealer-choice-5');

    await tester.ensureVisible(find.text('3'));
    await tester.tap(find.text('3'));
    await tester.pumpAndSettle();

    final chip = tester.widget<ChoiceChip>(
      find.byKey(const ValueKey('dealer-choice-0')),
    );
    expect(chip.selected, isTrue);
  });

  testWidgets('random dealer picks one of the players', (
    WidgetTester tester,
  ) async {
    await pumpScreen(tester, const NewGameScreen());
    await _fillNames(tester, ['Alice', 'Bob', 'Carol']);

    await tapKey(tester, 'random-dealer');

    expect(find.textContaining('deals first.'), findsOneWidget);
    final selected = List.generate(3, (index) {
      return tester
          .widget<ChoiceChip>(find.byKey(ValueKey('dealer-choice-$index')))
          .selected;
    });
    expect(selected.where((value) => value), hasLength(1));
  });
}
