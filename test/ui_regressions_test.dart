import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wizard_scorekeeper/screens/home_screen.dart';
import 'package:wizard_scorekeeper/screens/new_game_screen.dart';
import 'package:wizard_scorekeeper/screens/scoring_screen.dart';
import 'package:wizard_scorekeeper/services/game_setup.dart';

void main() {
  testWidgets('starting dealer lists the entered player names', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: NewGameScreen()));
    final names = <String>['Alice', 'Bob', 'Carol'];
    final nameFields = find.byType(TextFormField);

    for (var index = 0; index < names.length; index++) {
      await tester.enterText(nameFields.at(index), names[index]);
      await tester.pump();
    }

    final dropdowns = find.byType(DropdownButtonFormField<int>);
    expect(dropdowns, findsNWidgets(2));
    final dealerButton = tester.widget<DropdownButton<int>>(
      find.descendant(
        of: dropdowns.at(1),
        matching: find.byType(DropdownButton<int>),
      ),
    );
    expect(
      dealerButton.items?.map((item) => (item.child as Text).data).toList(),
      names,
    );
  });

  testWidgets('validation errors keep bid and actual inputs aligned', (
    WidgetTester tester,
  ) async {
    final game = createGame(playerNames: <String>['Alice', 'Bob', 'Carol']);
    await tester.pumpWidget(MaterialApp(home: ScoringScreen(game: game)));

    final nextButton = find.byKey(const ValueKey('next-round'));
    await tester.ensureVisible(nextButton);
    await tester.tap(nextButton);
    await tester.pump();

    final bidField = find.byKey(const ValueKey('bid-0-player-1'));
    final actualField = find.byKey(const ValueKey('actual-0-player-1'));
    await tester.ensureVisible(bidField);
    await tester.enterText(bidField, '1');
    await tester.pump();

    final bidInput = find.descendant(
      of: bidField,
      matching: find.byType(TextField),
    );
    final actualInput = find.descendant(
      of: actualField,
      matching: find.byType(TextField),
    );
    expect(tester.getTopLeft(bidInput).dy, tester.getTopLeft(actualInput).dy);
    expect(find.text('Actual is required'), findsWidgets);
  });

  testWidgets('About link shows icon, app details, email, and version', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));

    final aboutLink = find.byKey(const ValueKey('about-link'));
    await tester.ensureVisible(aboutLink);
    final aboutRect = tester.getRect(aboutLink);
    final scaffoldRect = tester.getRect(find.byType(Scaffold));
    expect(aboutRect.center.dy, greaterThan(scaffoldRect.center.dy));
    expect(scaffoldRect.bottom - aboutRect.bottom, lessThanOrEqualTo(32));
    await tester.tap(aboutLink);
    await tester.pumpAndSettle();

    expect(find.byType(AboutDialog), findsOneWidget);
    expect(find.byKey(const ValueKey('about-app-icon')), findsOneWidget);
    expect(find.text('Wizard Scorekeeper'), findsWidgets);
    expect(find.text('1.1.2'), findsOneWidget);
    expect(find.text('Contact: hummersoft@mailbox.org'), findsOneWidget);
  });
}
