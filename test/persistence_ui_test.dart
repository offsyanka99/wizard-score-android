import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_scorekeeper/models/game.dart';
import 'package:wizard_scorekeeper/models/game_library.dart';
import 'package:wizard_scorekeeper/models/game_session.dart';
import 'package:wizard_scorekeeper/models/round_entry.dart';
import 'package:wizard_scorekeeper/screens/new_game_screen.dart';
import 'package:wizard_scorekeeper/screens/results_screen.dart';
import 'package:wizard_scorekeeper/screens/scoring_screen.dart';
import 'package:wizard_scorekeeper/services/game_json.dart';
import 'package:wizard_scorekeeper/services/game_setup.dart';
import 'package:wizard_scorekeeper/services/game_storage.dart';

import 'test_helpers.dart';

final DateTime _timestamp = DateTime.utc(2025, 1, 2, 3, 4);

Game _game({int roundCount = 1}) {
  final base = createGame(playerNames: ['Alice', 'Bob', 'Carol']);
  return Game(
    players: base.players,
    rounds: List.generate(roundCount, (_) => <RoundEntry>[]),
    currentRound: 0,
    dealerIndex: 0,
    totals: List<int>.filled(3, 0),
  );
}

GameSession _session(String id, {int roundCount = 1}) {
  final game = _game(roundCount: roundCount);
  return GameSession.fromGame(game, id: id, updatedAt: _timestamp);
}

Future<GameStorage> _storage({
  Map<String, Object> initialValues = const <String, Object>{},
}) async {
  SharedPreferences.setMockInitialValues(initialValues);
  final preferences = await SharedPreferences.getInstance();
  return GameStorage(preferences, now: () => _timestamp);
}

Future<void> _enterValue(
  WidgetTester tester,
  String fieldKey,
  String value,
) async {
  await enterField(tester, find.byKey(ValueKey(fieldKey)), value);
}

Future<void> _pumpScoring(
  WidgetTester tester,
  GameSession session,
  GameStorage storage,
) async {
  await pumpScreen(
    tester,
    ScoringScreen(game: session.game, session: session, storage: storage),
  );
  await tester.pump();
}

void main() {
  testWidgets('home restores and resumes a saved current game', (
    WidgetTester tester,
  ) async {
    final storage = await _storage();
    await storage.saveCurrentGame(_session('saved'));

    await pumpApp(tester, storage: storage);

    expect(find.text('Current game'), findsOneWidget);
    expect(find.text('3 players · Round 1 of 1'), findsOneWidget);
    await tapKey(tester, 'resume-game');

    expect(find.byType(ScoringScreen), findsOneWidget);
    final screen = tester.widget<ScoringScreen>(find.byType(ScoringScreen));
    expect(screen.session?.id, 'saved');
  });

  testWidgets('new game requires confirmation and cancel preserves home', (
    WidgetTester tester,
  ) async {
    final storage = await _storage();
    await storage.saveCurrentGame(_session('saved'));
    await pumpApp(tester, storage: storage);

    await tapKey(tester, 'new-game');
    expect(
      find.text('Your current game will be kept in Past games. Continue?'),
      findsOneWidget,
    );
    final cancelRect = tester.getRect(
      find.byKey(const ValueKey('new-game-cancel')),
    );
    final confirmRect = tester.getRect(
      find.byKey(const ValueKey('new-game-confirm')),
    );
    expect(cancelRect.center.dy, confirmRect.center.dy);
    expect(cancelRect.right, lessThan(confirmRect.left));

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(NewGameScreen), findsNothing);
    expect(find.text('Current game'), findsOneWidget);

    await tapKey(tester, 'new-game');
    await tester.tap(find.text('Start new game'));
    await tester.pumpAndSettle();
    expect(find.byType(NewGameScreen), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(NewGameScreen), findsNothing);
    final library = await storage.loadLibrary();
    expect(library.currentGame?.id, 'saved');
    expect(library.pastGames, isEmpty);
  });

  testWidgets('new game offers the players of the last game', (
    WidgetTester tester,
  ) async {
    final storage = await _storage();
    await storage.saveCurrentGame(_session('saved'));
    await pumpApp(tester, storage: storage);

    await tapKey(tester, 'new-game');
    await tapKey(tester, 'new-game-confirm');
    await tapKey(tester, 'reuse-players');

    for (final (index, name) in ['Alice', 'Bob', 'Carol'].indexed) {
      final field = tester.widget<TextFormField>(
        find.byKey(ValueKey('player-name-$index')),
      );
      expect(field.controller?.text, name);
    }
  });

  testWidgets('past games can be deleted only after confirmation', (
    WidgetTester tester,
  ) async {
    final storage = await _storage();
    await storage.startNewGame(_session('old'));
    await storage.startNewGame(_session('active'));
    await pumpApp(tester, storage: storage);

    expect(find.text('Past games'), findsOneWidget);
    const deleteKey = ValueKey('delete-past-old');
    expect(find.byKey(deleteKey), findsOneWidget);

    await tapKey(tester, 'delete-past-old');
    expect(find.text('This action cannot be undone.'), findsOneWidget);
    final cancelRect = tester.getRect(
      find.byKey(const ValueKey('delete-cancel')),
    );
    final confirmRect = tester.getRect(
      find.byKey(const ValueKey('delete-confirm')),
    );
    expect(cancelRect.center.dy, confirmRect.center.dy);
    expect(cancelRect.right, lessThan(confirmRect.left));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byKey(deleteKey), findsOneWidget);

    await tapKey(tester, 'delete-past-old');
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.byKey(deleteKey), findsNothing);
    expect(find.text('Game deleted.'), findsOneWidget);

    final library = await storage.loadLibrary();
    expect(library.currentGame?.id, 'active');
    expect(library.pastGames, isEmpty);
  });

  testWidgets('home shows an empty state when there are no saved games', (
    WidgetTester tester,
  ) async {
    final storage = await _storage();
    await pumpApp(tester, storage: storage);

    expect(
      find.text('No saved games yet. Start a new game to begin.'),
      findsOneWidget,
    );
    expect(buttonByKey(tester, 'new-game').onPressed, isNotNull);
  });

  testWidgets('home reports corrupt saved data without crashing', (
    WidgetTester tester,
  ) async {
    final storage = await _storage(
      initialValues: {GameStorage.preferencesKey: 'not valid JSON'},
    );
    await pumpApp(tester, storage: storage);

    expect(find.text('Could not load saved games.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(buttonByKey(tester, 'new-game').onPressed, isNull);
  });

  testWidgets('home Retry reloads repaired saved data', (
    WidgetTester tester,
  ) async {
    final storage = await _storage(
      initialValues: {GameStorage.preferencesKey: 'not valid JSON'},
    );
    await pumpApp(tester, storage: storage);
    expect(find.text('Could not load saved games.'), findsOneWidget);

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      GameStorage.preferencesKey,
      encodeGameLibrary(GameLibrary()),
    );
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Could not load saved games.'), findsNothing);
    expect(
      find.text('No saved games yet. Start a new game to begin.'),
      findsOneWidget,
    );
  });

  testWidgets('corrupt saved data can be reset and is kept as a backup', (
    WidgetTester tester,
  ) async {
    final storage = await _storage(
      initialValues: {GameStorage.preferencesKey: 'not valid JSON'},
    );
    await pumpApp(tester, storage: storage);

    await tapKey(tester, 'reset-saved-data');
    await tapKey(tester, 'reset-confirm');

    expect(find.text('Could not load saved games.'), findsNothing);
    expect(buttonByKey(tester, 'new-game').onPressed, isNotNull);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString(GameStorage.backupKey), 'not valid JSON');
  });

  testWidgets('partial bid and tricks drafts are auto-saved', (
    WidgetTester tester,
  ) async {
    final storage = await _storage();
    final session = _session('draft');
    await _pumpScoring(tester, session, storage);

    await _enterValue(tester, 'bid-0-player-1', '1');
    await _enterValue(tester, 'actual-0-player-2', '0');

    final library = await storage.loadLibrary();
    expect(library.currentGame?.id, 'draft');
    expect(library.currentGame?.drafts[0][0].bidText, '1');
    expect(library.currentGame?.drafts[0][0].actualText, '');
    expect(library.currentGame?.drafts[0][1].bidText, '');
    expect(library.currentGame?.drafts[0][1].actualText, '0');
  });

  testWidgets('previous-round edits persist and commit on navigation', (
    WidgetTester tester,
  ) async {
    final storage = await _storage();
    final session = _session('editable', roundCount: 2);
    await _pumpScoring(tester, session, storage);

    final values = [
      [1, 1],
      [0, 0],
      [0, 0],
    ];
    for (var playerIndex = 0; playerIndex < values.length; playerIndex++) {
      final playerId = 'player-${playerIndex + 1}';
      await _enterValue(tester, 'bid-0-$playerId', '${values[playerIndex][0]}');
      await _enterValue(
        tester,
        'actual-0-$playerId',
        '${values[playerIndex][1]}',
      );
    }
    await tapKey(tester, 'next-round');
    await tapKey(tester, 'previous-round');

    await _enterValue(tester, 'actual-0-player-1', '0');
    await _enterValue(tester, 'actual-0-player-2', '1');
    var library = await storage.loadLibrary();
    expect(library.currentGame?.drafts[0][0].actualText, '0');

    await tapKey(tester, 'next-round');
    library = await storage.loadLibrary();
    expect(library.currentGame?.game.currentRound, 1);
    expect(library.currentGame?.game.rounds[0][0].actual, 0);
    expect(library.currentGame?.game.totals, [-10, -10, 20]);
  });

  testWidgets('leaving an edited round keeps stored totals in sync', (
    WidgetTester tester,
  ) async {
    final storage = await _storage();
    final session = _session('synced', roundCount: 3);
    await _pumpScoring(tester, session, storage);

    Future<void> enterRound(int round, List<List<int>> values) async {
      for (var playerIndex = 0; playerIndex < values.length; playerIndex++) {
        final playerId = 'player-${playerIndex + 1}';
        await _enterValue(
          tester,
          'bid-$round-$playerId',
          '${values[playerIndex][0]}',
        );
        await _enterValue(
          tester,
          'actual-$round-$playerId',
          '${values[playerIndex][1]}',
        );
      }
    }

    await enterRound(0, [
      [1, 1],
      [0, 0],
      [0, 0],
    ]);
    await tapKey(tester, 'next-round');
    await enterRound(1, [
      [2, 2],
      [0, 0],
      [0, 0],
    ]);
    await tapKey(tester, 'next-round');

    // Correct round 2 and leave it with Previous instead of Next.
    await tapKey(tester, 'previous-round');
    await _enterValue(tester, 'actual-1-player-1', '1');
    await _enterValue(tester, 'actual-1-player-2', '1');
    await tapKey(tester, 'previous-round');

    final library = await storage.loadLibrary();
    expect(library.currentGame?.game.currentRound, 0);
    expect(library.currentGame?.game.totals, [20, 10, 40]);
  });

  testWidgets('finishing a game archives it and clears current game', (
    WidgetTester tester,
  ) async {
    final storage = await _storage();
    final session = _session('finished');
    await _pumpScoring(tester, session, storage);

    for (var playerIndex = 0; playerIndex < 3; playerIndex++) {
      final playerId = 'player-${playerIndex + 1}';
      await _enterValue(tester, 'bid-0-$playerId', '0');
      await _enterValue(
        tester,
        'actual-0-$playerId',
        playerIndex == 0 ? '1' : '0',
      );
    }
    await tapKey(tester, 'next-round');

    expect(find.byType(ResultsScreen), findsOneWidget);
    // The finished game cannot be edited by navigating back to it.
    expect(find.byType(ScoringScreen), findsNothing);
    final library = await storage.loadLibrary();
    expect(library.currentGame, isNull);
    expect(library.pastGames, hasLength(1));
    expect(library.pastGames.single.id, 'finished');
    expect(library.pastGames.single.game.rounds.single, hasLength(3));
    expect(library.pastGames.single.isComplete, isTrue);
  });
}
