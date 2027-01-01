import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_scorekeeper/models/game.dart';
import 'package:wizard_scorekeeper/models/game_library.dart';
import 'package:wizard_scorekeeper/models/game_session.dart';
import 'package:wizard_scorekeeper/models/round_draft.dart';
import 'package:wizard_scorekeeper/models/round_entry.dart';
import 'package:wizard_scorekeeper/services/game_json.dart';
import 'package:wizard_scorekeeper/services/game_setup.dart';
import 'package:wizard_scorekeeper/services/game_storage.dart';

final DateTime _timestamp = DateTime.utc(2025, 1, 2, 3, 4);

Game _game() {
  final base = createGame(playerNames: ['Alice', 'Bob', 'Carol']);
  return Game(
    players: base.players,
    rounds: List.generate(1, (_) => <RoundEntry>[]),
    currentRound: 0,
    dealerIndex: 0,
    totals: List<int>.filled(3, 0),
  );
}

List<List<RoundDraft>> _emptyDrafts() {
  return List.generate(1, (_) {
    return List.generate(3, (_) => const RoundDraft());
  });
}

GameSession _session(String id, {List<List<RoundDraft>>? drafts}) {
  return GameSession(
    id: id,
    updatedAt: _timestamp,
    game: _game(),
    drafts: drafts ?? _emptyDrafts(),
  );
}

Future<GameStorage> _storage({
  Map<String, Object> initialValues = const <String, Object>{},
}) async {
  SharedPreferences.setMockInitialValues(initialValues);
  final preferences = await SharedPreferences.getInstance();
  return GameStorage(preferences, now: () => _timestamp);
}

void main() {
  test('JSON round trip preserves sessions and partial drafts', () {
    final current = _session(
      'current',
      drafts: [
        [
          const RoundDraft(bidText: '1', actualText: ''),
          const RoundDraft(bidText: '', actualText: '0'),
          const RoundDraft(bidText: 'not-a-number', actualText: ''),
        ],
      ],
    );
    final past = _session('past');

    final decoded = decodeGameLibrary(
      encodeGameLibrary(GameLibrary(currentGame: current, pastGames: [past])),
    );

    expect(decoded.currentGame?.id, 'current');
    expect(decoded.currentGame?.drafts[0][0].bidText, '1');
    expect(decoded.currentGame?.drafts[0][0].actualText, '');
    expect(decoded.currentGame?.drafts[0][1].actualText, '0');
    expect(decoded.currentGame?.drafts[0][2].bid, isNull);
    expect(decoded.pastGames.map((session) => session.id), ['past']);
  });

  test('JSON decoder rejects malformed and unsupported data', () {
    expect(() => decodeGameLibrary('not json'), throwsFormatException);
    expect(
      () => decodeGameLibrary(jsonEncode(<String, Object?>{'version': 2})),
      throwsFormatException,
    );
    expect(
      () => decodeGameLibrary(
        jsonEncode(<String, Object?>{
          'version': 1,
          'currentGame': <String, Object?>{'id': 'broken'},
          'pastGames': <Object?>[],
        }),
      ),
      throwsFormatException,
    );
    expect(
      () => decodeGameLibrary(
        jsonEncode(<String, Object?>{'version': 1, 'currentGame': null}),
      ),
      throwsFormatException,
    );
    expect(
      decodeGameLibrary(
        jsonEncode(<String, Object?>{
          'version': 1,
          'currentGame': null,
          'pastGames': <Object?>[],
        }),
      ).currentGame,
      isNull,
    );
  });

  test('saved current game survives a new storage instance', () async {
    final storage = await _storage();
    final session = _session(
      'current',
      drafts: [
        [
          const RoundDraft(bidText: '1', actualText: ''),
          const RoundDraft(),
          const RoundDraft(),
        ],
      ],
    );
    await storage.saveCurrentGame(session);

    final preferences = await SharedPreferences.getInstance();
    final restarted = GameStorage(preferences, now: () => _timestamp);
    final library = await restarted.loadLibrary();

    expect(library.currentGame?.id, 'current');
    expect(library.currentGame?.drafts[0][0].bidText, '1');
    expect(library.currentGame?.drafts[0][0].actualText, '');
    expect(library.pastGames, isEmpty);
  });

  test('queued writes cannot overwrite a newer draft', () async {
    final storage = await _storage();
    final older = _session(
      'current',
      drafts: [
        [
          const RoundDraft(bidText: '0'),
          const RoundDraft(),
          const RoundDraft(),
        ],
      ],
    );
    final newer = _session(
      'current',
      drafts: [
        [
          const RoundDraft(bidText: '1'),
          const RoundDraft(),
          const RoundDraft(),
        ],
      ],
    );

    await Future.wait([
      storage.saveCurrentGame(older),
      storage.saveCurrentGame(newer),
    ]);
    final library = await storage.loadLibrary();

    expect(library.currentGame?.drafts[0][0].bidText, '1');
  });

  test('starting and completing games archive sessions correctly', () async {
    final storage = await _storage();
    final first = _session('first');
    final second = _session('second');

    await storage.startNewGame(first);
    await storage.startNewGame(second);
    var library = await storage.loadLibrary();
    expect(library.currentGame?.id, 'second');
    expect(library.pastGames.map((session) => session.id), ['first']);

    await storage.completeGame(second);
    library = await storage.loadLibrary();
    expect(library.currentGame, isNull);
    expect(library.pastGames.map((session) => session.id), ['second', 'first']);

    await storage.deletePastGame('first');
    library = await storage.loadLibrary();
    expect(library.pastGames.map((session) => session.id), ['second']);
  });

  test('deleting a past game leaves the active game untouched', () async {
    final storage = await _storage();
    await storage.startNewGame(_session('first'));
    await storage.startNewGame(_session('second'));

    await storage.deletePastGame('first');
    final library = await storage.loadLibrary();

    expect(library.currentGame?.id, 'second');
    expect(library.pastGames, isEmpty);
  });

  test('corrupt preferences produce a safe storage error', () async {
    final storage = await _storage(
      initialValues: {GameStorage.preferencesKey: 'not valid JSON'},
    );

    await expectLater(
      storage.loadLibrary(),
      throwsA(isA<GameStorageException>()),
    );
  });

  test('resetLibrary backs up unreadable data and starts empty', () async {
    final storage = await _storage(
      initialValues: {GameStorage.preferencesKey: 'not valid JSON'},
    );

    await storage.resetLibrary();
    final library = await storage.loadLibrary();
    final preferences = await SharedPreferences.getInstance();

    expect(library.currentGame, isNull);
    expect(library.pastGames, isEmpty);
    expect(preferences.getString(GameStorage.backupKey), 'not valid JSON');
  });
}
