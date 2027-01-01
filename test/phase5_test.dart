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

import 'test_helpers.dart';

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
  await enterField(tester, find.byKey(ValueKey(key)), value);
}

Future<void> _fillNames(WidgetTester tester, int count) async {
  final nameFields = find.byType(TextFormField);
  for (var index = 0; index < count; index++) {
    await enterField(tester, nameFields.at(index), 'Player ${index + 1}');
  }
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

  test('share text contains ranked standings and optional notes', () {
    final session = _phase5Session(
      'share',
      noEvenTotalBids: true,
      trumpSuits: <String>['Hearts'],
    );
    final text = const ResultShare().buildText(
      session.game,
      noEvenTotalBids: session.noEvenTotalBids,
      trumpSuits: session.trumpSuits,
    );

    expect(text, contains('Final standings:'));
    expect(text, contains('1. Alice: 0'));
    // Tied players share a place.
    expect(text, contains('1. Bob: 0'));
    expect(text, contains('Joint winners: Alice, Bob, Carol'));
    expect(
      text,
      contains("Optional rule: total bids can't equal the tricks in a round."),
    );
    expect(text, contains('Round 1: Hearts'));
  });

  test('share text names a single winner', () {
    final text = const ResultShare().buildText(
      _completedPhase5Session('won').game,
    );

    expect(text, contains('1. Alice: 30'));
    expect(text, contains('2. Bob: 20'));
    expect(text, contains('2. Carol: 20'));
    expect(text, contains('Winner: Alice'));
    expect(text, isNot(contains('Optional rule')));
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
    await pumpScreen(
      tester,
      ResultsScreen(
        game: session.game,
        session: session,
        shareTextHandler: (text) async {
          sharedText = text;
        },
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

  testWidgets('results screen reports share failures', (
    WidgetTester tester,
  ) async {
    final session = _completedPhase5Session('fails');
    await pumpScreen(
      tester,
      ResultsScreen(
        game: session.game,
        session: session,
        shareTextHandler: (text) async => throw StateError('no share sheet'),
      ),
    );

    await tester.tap(find.byKey(const Key('share-results')));
    await tester.pumpAndSettle();

    expect(find.text('Could not share results.'), findsOneWidget);
  });

  testWidgets('past game tiles open the saved results', (
    WidgetTester tester,
  ) async {
    final storage = await _phase5Storage();
    await storage.startNewGame(_completedPhase5Session('old'));
    await storage.startNewGame(_phase5Session('active'));
    await pumpScreen(tester, HomeScreen(storage: storage));
    await tester.pumpAndSettle();

    await tapKey(tester, 'view-past-old');

    expect(find.byType(ResultsScreen), findsOneWidget);
    expect(find.text('Back to History'), findsOneWidget);
  });

  testWidgets('finished games can be reopened to correct scores', (
    WidgetTester tester,
  ) async {
    final storage = await _phase5Storage();
    await storage.completeGame(_completedPhase5Session('done'));
    final session = (await storage.loadLibrary()).pastGames.single;
    await pumpScreen(
      tester,
      ResultsScreen(game: session.game, session: session, storage: storage),
    );

    await tapKey(tester, 'reopen-game');
    await tapKey(tester, 'reopen-confirm');

    expect(find.byType(ScoringScreen), findsOneWidget);
    expect(find.text('Round 1 of 1'), findsOneWidget);
    final library = await storage.loadLibrary();
    expect(library.currentGame?.id, 'done');
    expect(library.pastGames, isEmpty);
  });

  testWidgets('play again starts setup with the same players', (
    WidgetTester tester,
  ) async {
    final session = _completedPhase5Session('rematch');
    await pumpScreen(
      tester,
      ResultsScreen(game: session.game, session: session),
    );

    await tapKey(tester, 'play-again');

    expect(find.byType(NewGameScreen), findsOneWidget);
    for (final (index, name) in ['Alice', 'Bob', 'Carol'].indexed) {
      final field = tester.widget<TextFormField>(
        find.byKey(ValueKey('player-name-$index')),
      );
      expect(field.controller?.text, name);
    }
  });

  testWidgets('unfinished past games resume without losing the active game', (
    WidgetTester tester,
  ) async {
    final storage = await _phase5Storage();
    await storage.startNewGame(_phase5Session('unfinished'));
    await storage.startNewGame(_phase5Session('active'));
    await pumpScreen(tester, HomeScreen(storage: storage));
    await tester.pumpAndSettle();

    expect(find.textContaining('In progress · Round 1 of 1'), findsOneWidget);
    await tapKey(tester, 'view-past-unfinished');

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
    await pumpScreen(tester, NewGameScreen(storage: storage));
    await _fillNames(tester, 3);
    await tapKey(tester, 'no-even-bids');
    await tapKey(tester, 'start-game');

    final library = await storage.loadLibrary();
    expect(library.currentGame?.noEvenTotalBids, isTrue);
  });

  testWidgets('back from scoring returns home instead of the setup form', (
    WidgetTester tester,
  ) async {
    final storage = await _phase5Storage();
    await pumpApp(tester, storage: storage);
    await tapKey(tester, 'new-game');

    await _fillNames(tester, 3);
    await tapKey(tester, 'start-game');
    expect(find.byType(ScoringScreen), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(NewGameScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Current game'), findsOneWidget);
    final library = await storage.loadLibrary();
    expect(library.pastGames, isEmpty);
  });

  testWidgets(
    'trump quick picks auto-save and the rule warning is non-blocking',
    (WidgetTester tester) async {
      final storage = await _phase5Storage();
      final session = _phase5Session(
        'notes',
        roundCount: 2,
        noEvenTotalBids: true,
      );
      await pumpScreen(
        tester,
        ScoringScreen(game: session.game, session: session, storage: storage),
      );
      await tester.pump();

      await tapKey(tester, 'trump-0-hearts');
      // One card is dealt in round 1, so bids of 1 + 0 + 0 match the tricks.
      await _enterPhase5Text(tester, 'bid-0-player-2', '1');
      await _enterPhase5Text(tester, 'bid-0-player-3', '0');
      expect(
        textOf(tester, 'forbidden-bid-0'),
        "Dealer can't bid 0 this round.",
      );
      await _enterPhase5Text(tester, 'bid-0-player-1', '0');

      expect(find.byKey(const ValueKey('even-bids-warning')), findsOneWidget);
      expect(buttonByKey(tester, 'next-round').onPressed, isNotNull);
      final library = await storage.loadLibrary();
      expect(library.currentGame?.trumpSuits[0], 'Hearts');
      expect(library.currentGame?.noEvenTotalBids, isTrue);
    },
  );

  testWidgets('bids that miss the tricks do not trigger the rule warning', (
    WidgetTester tester,
  ) async {
    final session = _phase5Session('parity', noEvenTotalBids: true);
    await pumpScreen(
      tester,
      ScoringScreen(game: session.game, session: session),
    );

    // A total of 0 is even but differs from the 1 card dealt.
    for (var playerIndex = 0; playerIndex < 3; playerIndex++) {
      await _enterPhase5Text(tester, 'bid-0-player-${playerIndex + 1}', '0');
    }

    expect(find.byKey(const ValueKey('even-bids-warning')), findsNothing);
  });

  testWidgets('custom trump notes are kept as free text', (
    WidgetTester tester,
  ) async {
    final storage = await _phase5Storage();
    final session = _phase5Session('custom');
    await pumpScreen(
      tester,
      ScoringScreen(game: session.game, session: session, storage: storage),
    );
    await tester.pump();

    await tapKey(tester, 'trump-0-other');
    await _enterPhase5Text(tester, 'trump-note-0', 'Blue (Humans)');

    final library = await storage.loadLibrary();
    expect(library.currentGame?.trumpSuits[0], 'Blue (Humans)');
  });

  testWidgets('the rule can be toggled during a game', (
    WidgetTester tester,
  ) async {
    final storage = await _phase5Storage();
    final session = _phase5Session('toggle');
    await pumpScreen(
      tester,
      ScoringScreen(game: session.game, session: session, storage: storage),
    );
    await tester.pump();

    await tapKey(tester, 'scoring-menu');
    await tapKey(tester, 'no-even-bids-scoring');

    final library = await storage.loadLibrary();
    expect(library.currentGame?.noEvenTotalBids, isTrue);
  });
}
