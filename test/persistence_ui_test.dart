import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_scorekeeper/main.dart';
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

Future<void> _pumpHome(WidgetTester tester, GameStorage storage) async {
  await tester.pumpWidget(ProviderScope(child: MyApp(storage: storage)));
  await tester.pumpAndSettle();
}

Future<void> _enterValue(
  WidgetTester tester,
  String fieldKey,
  String value,
) async {
  final field = find.byKey(ValueKey(fieldKey));
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pump();
}

Future<void> _tapKey(WidgetTester tester, String key) async {
  final button = find.byKey(ValueKey(key));
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('home restores and resumes a saved current game', (
    WidgetTester tester,
  ) async {
    final storage = await _storage();
    await storage.saveCurrentGame(_session('saved'));

    await _pumpHome(tester, storage);

    expect(find.text('Current game'), findsOneWidget);
    expect(find.byKey(const ValueKey('resume-game')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('resume-game')));
    await tester.pumpAndSettle();

    expect(find.byType(ScoringScreen), findsOneWidget);
    final screen = tester.widget<ScoringScreen>(find.byType(ScoringScreen));
    expect(screen.session?.id, 'saved');
  });

  testWidgets('new game requires confirmation and cancel preserves home', (
    WidgetTester tester,
  ) async {
    final storage = await _storage();
    await storage.saveCurrentGame(_session('saved'));
    await _pumpHome(tester, storage);

    await tester.tap(find.byKey(const ValueKey('new-game')));
    await tester.pumpAndSettle();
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

    await tester.tap(find.byKey(const ValueKey('new-game')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start New Game'));
    await tester.pumpAndSettle();
    expect(find.byType(NewGameScreen), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(NewGameScreen), findsNothing);
    final library = await storage.loadLibrary();
    expect(library.currentGame?.id, 'saved');
    expect(library.pastGames, isEmpty);
  });

  testWidgets('past games can be deleted only after confirmation', (
    WidgetTester tester,
  ) async {
    final storage = await _storage();
    await storage.startNewGame(_session('old'));
    await storage.startNewGame(_session('active'));
    await _pumpHome(tester, storage);

    expect(find.text('Past games'), findsOneWidget);
    final deleteKey = ValueKey('delete-past-old');
    expect(find.byKey(deleteKey), findsOneWidget);

    await tester.ensureVisible(find.byKey(deleteKey));
    await tester.tap(find.byKey(deleteKey));
    await tester.pumpAndSettle();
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

    await tester.ensureVisible(find.byKey(deleteKey));
    await tester.tap(find.byKey(deleteKey));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.byKey(deleteKey), findsNothing);

    final library = await storage.loadLibrary();
    expect(library.currentGame?.id, 'active');
    expect(library.pastGames, isEmpty);
  });

  testWidgets('home shows an empty state when there are no saved games', (
    WidgetTester tester,
  ) async {
    final storage = await _storage();
    await _pumpHome(tester, storage);

    expect(
      find.text('No saved games yet. Start a new game to begin.'),
      findsOneWidget,
    );
    final button = tester.widget<ElevatedButton>(
      find.byKey(const ValueKey('new-game')),
    );
    expect(button.onPressed, isNotNull);
  });

  testWidgets('home reports corrupt saved data without crashing', (
    WidgetTester tester,
  ) async {
    final storage = await _storage(
      initialValues: {GameStorage.preferencesKey: 'not valid JSON'},
    );
    await _pumpHome(tester, storage);

    expect(find.text('Could not load saved games.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    final button = tester.widget<ElevatedButton>(
      find.byKey(const ValueKey('new-game')),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('home Retry reloads repaired saved data', (
    WidgetTester tester,
  ) async {
    final storage = await _storage(
      initialValues: {GameStorage.preferencesKey: 'not valid JSON'},
    );
    await _pumpHome(tester, storage);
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

  testWidgets('partial bid and actual drafts are auto-saved', (
    WidgetTester tester,
  ) async {
    final storage = await _storage();
    final session = _session('draft');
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
    await _tapKey(tester, 'next-round');
    await _tapKey(tester, 'previous-round');

    await _enterValue(tester, 'actual-0-player-1', '0');
    await _enterValue(tester, 'actual-0-player-2', '1');
    var library = await storage.loadLibrary();
    expect(library.currentGame?.drafts[0][0].actualText, '0');

    await _tapKey(tester, 'next-round');
    library = await storage.loadLibrary();
    expect(library.currentGame?.game.currentRound, 1);
    expect(library.currentGame?.game.rounds[0][0].actual, 0);
    expect(library.currentGame?.game.totals, [-10, -10, 20]);
  });

  testWidgets('finishing a game archives it and clears current game', (
    WidgetTester tester,
  ) async {
    final storage = await _storage();
    final session = _session('finished');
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

    for (var playerIndex = 0; playerIndex < 3; playerIndex++) {
      final playerId = 'player-${playerIndex + 1}';
      await _enterValue(tester, 'bid-0-$playerId', '0');
      await _enterValue(
        tester,
        'actual-0-$playerId',
        playerIndex == 0 ? '1' : '0',
      );
    }
    await _tapKey(tester, 'next-round');

    expect(find.byType(ResultsScreen), findsOneWidget);
    final library = await storage.loadLibrary();
    expect(library.currentGame, isNull);
    expect(library.pastGames, hasLength(1));
    expect(library.pastGames.single.id, 'finished');
    expect(library.pastGames.single.game.rounds.single, hasLength(3));

    final backButton = find.text('Back to Scoring');
    await tester.ensureVisible(backButton);
    await tester.tap(backButton);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('game-completed')), findsOneWidget);
    final bidField = tester.widget<TextFormField>(
      find.byKey(const ValueKey('bid-0-player-1')),
    );
    expect(bidField.enabled, isFalse);
    final nextButton = tester.widget<ElevatedButton>(
      find.byKey(const ValueKey('next-round')),
    );
    expect(nextButton.onPressed, isNull);
    final afterBack = await storage.loadLibrary();
    expect(afterBack.currentGame, isNull);
    expect(afterBack.pastGames.single.id, 'finished');
  });
}
