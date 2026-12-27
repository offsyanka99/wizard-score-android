import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wizard_scorekeeper/main.dart';
import 'package:wizard_scorekeeper/screens/new_game_screen.dart';
import 'package:wizard_scorekeeper/screens/scoring_screen.dart';

void main() {
  testWidgets('setup validates player names before navigation', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: MyApp()));
    await tester.tap(find.text('New Game'));
    await tester.pumpAndSettle();

    expect(find.byType(NewGameScreen), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(3));

    await tester.ensureVisible(find.text('Start Game'));
    await tester.tap(find.text('Start Game'));
    await tester.pump();

    expect(find.text('Enter a player name'), findsNWidgets(3));
    expect(find.byType(ScoringScreen), findsNothing);
  });

  testWidgets('start game navigates with an initialized game', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: MyApp()));
    await tester.tap(find.text('New Game'));
    await tester.pumpAndSettle();

    final nameFields = find.byType(TextFormField);
    for (var index = 0; index < 3; index++) {
      final field = nameFields.at(index);
      await tester.ensureVisible(field);
      await tester.enterText(field, 'Player ${index + 1}');
    }

    await tester.ensureVisible(find.text('Start Game'));
    await tester.tap(find.text('Start Game'));
    await tester.pumpAndSettle();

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
}
