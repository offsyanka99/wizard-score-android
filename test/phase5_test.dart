import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_scorekeeper/models/game.dart';
import 'package:wizard_scorekeeper/models/game_library.dart';
import 'package:wizard_scorekeeper/models/game_session.dart';
import 'package:wizard_scorekeeper/models/round_entry.dart';
import 'package:wizard_scorekeeper/screens/home_screen.dart';
import 'package:wizard_scorekeeper/screens/new_game_screen.dart';
import 'package:wizard_scorekeeper/screens/results_screen.dart';
import 'package:wizard_scorekeeper/screens/scoring_screen.dart';
import 'package:wizard_scorekeeper/services/game_json.dart';
import 'package:wizard_scorekeeper/services/game_setup.dart';
import 'package:wizard_scorekeeper/services/game_storage.dart';
import 'package:wizard_scorekeeper/services/result_share.dart';

final DateTime _phase5Timestamp = DateTime.utc(2025, 2, 3, 4, 5);

Game _phase5Game({int roundCount = 1}) {
  final base = createGame(playerNames: ['Alice', 'Bob', 'Carol']);
  return Game(
    players: base.players,
    rounds: List.generate(roundCount, (_) => <RoundEntry>[]),
    currentRound: 0,
    dealerIndex: 0,
    totals: List<int>.filled(3, 0),
  );
}

GameSession _phase5Session(
  String id, {
  int roundCount = 1,
  bool noEvenTotalBids = false,
  List<String>? trumpSuits,
}) {
  return GameSession.fromGame(
    _phase5Game(roundCount: roundCount),
    id: id,
    updatedAt: _phase5Timestamp,
    noEvenTotalBids: noEvenTotalBids,
    trumpSuits: trumpSuits,
  );
}

GameSession _completedPhase5Session(String id) {
  final base = createGame(playerNames: ['Alice', 'Bob', 'Carol']);
  final game = Game(
    players: base.players,
    rounds: <List<RoundEntry>>[
      <RoundEntry>[
        const RoundEntry(bid: 1, actual: 1, roundScore: 30),
        const RoundEntry(bid: 0, actual: 0, roundScore: 20),
        const RoundEntry(bid: 0, actual: 0, roundScore: 20),
      ],
    ],
    currentRound: 0,
    dealerIndex: 0,
    totals: <int>[30, 20, 20],
  );
  return GameSession.fromGame(game, id: id, updatedAt: _phase5Timestamp);
}

Future<GameStorage> _phase5Storage() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final preferences = await SharedPreferences.getInstance();
  return GameStorage(preferences, now: () => _phase5Timestamp);
}

Future<void> _enterPhase5Text(
  WidgetTester tester,
  String key,
  String value,
) async {
  final field = find.byKey(ValueKey(key));
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pump();
}

void main() {
  test('optional rules and trump notes survive JSON and old saves', () {
    final session = _phase5Session(
      'optional',
      noEvenTotalBids: true,
      trumpSuits: <String>['Hearts'],
    );
    final encoded = jsonDecode(
      encodeGameLibrary(GameLibrary(currentGame: session)),
    ) as Map<String, dynamic>;
    final decoded = decodeGameLibrary(jsonEncode(encoded));

    expect(decoded.currentGame?.noEvenTotalBids, isTrue);
    expect(decoded.currentGame?.trumpSuits, <String>['Hearts']);

    final current = encoded['currentGame'] as Map<String, dynamic>;
    current.remove('noEvenTotalBids');
    current.remove('trumpSuits');
    final oldDecoded = decodeGameLibrary(jsonEncode(encoded));
    expect(oldDecoded.currentGame?.noEvenTotalBids, isFalse);
    expect(
      oldDecoded.currentGame?.trumpSuits,
      List<String>.filled(session.game.rounds.length, ''),
    );
  });

  test('share text contains sorted standings and optional notes', () {
    final session = _phase5Session(
      'share',
      noEvenTotalBids: true,
      trumpSuits: <String>['Hearts'],
    );
    final text = ResultShare().buildText(
      session.game,
      noEvenTotalBids: session.noEvenTotalBids,
      trumpSuits: session.trumpSuits,
    );

    expect(text, contains('Final standings:'));
    expect(text, contains('Alice: 0'));
    expect(text, contains('Optional rule: no even total bids.'));
    expect(text, contains('Round 1: Hearts'));
  });

  testWidgets('results screen uses the platform share handler', (
    WidgetTester tester,
  ) async {
    final session = _phase5Session(
      'shared',
      noEvenTotalBids: true,
      trumpSuits: <String>['Hearts'],
    );
    String? sharedText;
    await tester.pumpWidget(
      MaterialApp(
        home: ResultsScreen(
          game: session.game,
          session: session,
          shareTextHandler: (text) async {
            sharedText = text;
          },
        ),
      ),
    );

    final button = find.byKey(const Key('share-results'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();

    expect(sharedText, isNotNull);
    expect(sharedText!, contains('Final standings:'));
    expect(sharedText!, contains('Round 1: Hearts'));
  });

  testWidgets('past game tiles open the saved results', (
    WidgetTester tester,
  ) async {
    final storage = await _phase5Storage();
    await storage.startNewGame(_completedPhase5Session('old'));
    await storage.startNewGame(_phase5Session('active'));
    await tester.pumpWidget(MaterialApp(home: HomeScreen(storage: storage)));
    await tester.pumpAndSettle();

    final viewButton = find.byKey(const ValueKey('view-past-old'));
    await tester.ensureVisible(viewButton);
    await tester.tap(viewButton);
    await tester.pumpAndSettle();

    expect(find.byType(ResultsScreen), findsOneWidget);
    expect(find.text('Back to History'), findsOneWidget);
  });

  testWidgets('unfinished past games resume without losing the active game', (
    WidgetTester tester,
  ) async {
    final storage = await _phase5Storage();
    await storage.startNewGame(_phase5Session('unfinished'));
    await storage.startNewGame(_phase5Session('active'));
    await tester.pumpWidget(MaterialApp(home: HomeScreen(storage: storage)));
    await tester.pumpAndSettle();

    expect(find.textContaining('In progress · Round 1 of 1'), findsOneWidget);
    final viewButton = find.byKey(const ValueKey('view-past-unfinished'));
    await tester.ensureVisible(viewButton);
    await tester.tap(viewButton);
    await tester.pumpAndSettle();

    expect(find.byType(ScoringScreen), findsOneWidget);
    expect(find.byType(ResultsScreen), findsNothing);
    final screen = tester.widget<ScoringScreen>(find.byType(ScoringScreen));
    expect(screen.session?.id, 'unfinished');
    final library = await storage.loadLibrary();
    expect(library.currentGame?.id, 'unfinished');
    expect(library.pastGames.map((game) => game.id), contains('active'));
  });

  testWidgets('new game setup persists the optional-rule toggle', (
    WidgetTester tester,
  ) async {
    final storage = await _phase5Storage();
    await tester.pumpWidget(MaterialApp(home: NewGameScreen(storage: storage)));
    final nameFields = find.byType(TextFormField);
    for (var index = 0; index < 3; index++) {
      await tester.ensureVisible(nameFields.at(index));
      await tester.enterText(nameFields.at(index), 'Player ${index + 1}');
    }
    await tester.tap(find.byKey(const Key('no-even-bids')));
    await tester.pump();
    await tester.ensureVisible(find.text('Start Game'));
    await tester.tap(find.text('Start Game'));
    await tester.pumpAndSettle();

    final library = await storage.loadLibrary();
    expect(library.currentGame?.noEvenTotalBids, isTrue);
  });

  testWidgets('setup is editable again after returning from scoring', (
    WidgetTester tester,
  ) async {
    final storage = await _phase5Storage();
    await tester.pumpWidget(MaterialApp(home: HomeScreen(storage: storage)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('new-game')));
    await tester.pumpAndSettle();

    final nameFields = find.byType(TextFormField);
    for (var index = 0; index < 3; index++) {
      await tester.ensureVisible(nameFields.at(index));
      await tester.enterText(nameFields.at(index), 'Player ${index + 1}');
    }
    await tester.ensureVisible(find.text('Start Game'));
    await tester.tap(find.text('Start Game'));
    await tester.pumpAndSettle();
    expect(find.byType(ScoringScreen), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(NewGameScreen), findsOneWidget);
    expect(find.text('Starting…'), findsNothing);
    final startButton = tester.widget<ElevatedButton>(
      find.ancestor(
        of: find.text('Start Game'),
        matching: find.byType(ElevatedButton),
      ),
    );
    expect(startButton.onPressed, isNotNull);
  });

  testWidgets('trump notes auto-save and even-bids warning is non-blocking', (
    WidgetTester tester,
  ) async {
    final storage = await _phase5Storage();
    final session = _phase5Session(
      'notes',
      roundCount: 2,
      noEvenTotalBids: true,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ScoringScreen(
          game: session.game,
          session: session,
          storage: storage,
        ),
      ),
    );
    await tester.pump();

    await _enterPhase5Text(tester, 'trump-note-0', 'Hearts');
    for (var playerIndex = 0; playerIndex < 3; playerIndex++) {
      await _enterPhase5Text(tester, 'bid-0-player-${playerIndex + 1}', '0');
    }

    expect(find.byKey(const ValueKey('even-bids-warning')), findsOneWidget);
    final nextButton = tester.widget<ElevatedButton>(
      find.byKey(const ValueKey('next-round')),
    );
    expect(nextButton.onPressed, isNotNull);
    final library = await storage.loadLibrary();
    expect(library.currentGame?.trumpSuits[0], 'Hearts');
    expect(library.currentGame?.noEvenTotalBids, isTrue);
  });
}
