import 'dart:convert';

import '../models/game.dart';
import '../models/game_library.dart';
import '../models/game_session.dart';
import '../models/player.dart';
import '../models/round_draft.dart';
import '../models/round_entry.dart';

/// Serializes the complete persisted library as versioned JSON.
String encodeGameLibrary(GameLibrary library) {
  final current = library.currentGame;
  return jsonEncode(<String, Object?>{
    'version': 1,
    'currentGame': current == null ? null : _encodeSession(current),
    'pastGames': library.pastGames.map(_encodeSession).toList(),
  });
}

/// Restores a library, rejecting malformed or incompatible data.
GameLibrary decodeGameLibrary(String source) {
  final root = _asMap(jsonDecode(source));
  if (_asInt(root['version']) != 1) {
    throw const FormatException('Unsupported saved game version.');
  }

  final currentValue = root['currentGame'];
  return GameLibrary(
    currentGame: currentValue == null ? null : _decodeSession(currentValue),
    pastGames: _asList(root['pastGames']).map(_decodeSession).toList(),
  );
}

Map<String, Object?> _encodeSession(GameSession session) {
  final game = session.game;
  return <String, Object?>{
    'id': session.id,
    'updatedAt': session.updatedAt.toIso8601String(),
    'noEvenTotalBids': session.noEvenTotalBids,
    'trumpSuits': session.trumpSuits,
    'game': <String, Object?>{
      'players': game.players
          .map(
            (player) => <String, Object?>{'id': player.id, 'name': player.name},
          )
          .toList(),
      'rounds': game.rounds
          .map(
            (round) => round
                .map(
                  (entry) => <String, Object?>{
                    'bid': entry.bid,
                    'actual': entry.actual,
                    'roundScore': entry.roundScore,
                  },
                )
                .toList(),
          )
          .toList(),
      'currentRound': game.currentRound,
      'dealerIndex': game.dealerIndex,
      'totals': game.totals,
    },
    'drafts': session.drafts
        .map(
          (round) => round
              .map(
                (draft) => <String, Object?>{
                  'bidText': draft.bidText,
                  'actualText': draft.actualText,
                },
              )
              .toList(),
        )
        .toList(),
  };
}

GameSession _decodeSession(Object? value) {
  final sessionMap = _asMap(value);
  final gameMap = _asMap(sessionMap['game']);
  final players = _asList(gameMap['players']).map((playerValue) {
    final playerMap = _asMap(playerValue);
    return Player(
      id: _asText(playerMap['id']),
      name: _asText(playerMap['name']),
    );
  }).toList();
  final rounds = _asList(gameMap['rounds']).map((roundValue) {
    return _asList(roundValue).map((entryValue) {
      final entryMap = _asMap(entryValue);
      return RoundEntry(
        bid: _asInt(entryMap['bid']),
        actual: _asInt(entryMap['actual']),
        roundScore: _asInt(entryMap['roundScore']),
      );
    }).toList();
  }).toList();
  final totals = _asList(gameMap['totals']).map(_asInt).toList();
  final currentRound = _asInt(gameMap['currentRound']);
  final dealerIndex = _asInt(gameMap['dealerIndex']);

  if (players.isEmpty ||
      rounds.isEmpty ||
      totals.length != players.length ||
      currentRound < 0 ||
      currentRound >= rounds.length ||
      dealerIndex < 0 ||
      dealerIndex >= players.length) {
    throw const FormatException('Invalid saved game state.');
  }
  for (final round in rounds) {
    if (round.length > players.length) {
      throw const FormatException('Invalid saved round state.');
    }
  }

  final drafts = _asList(sessionMap['drafts']).map((roundValue) {
    return _asList(roundValue).map((draftValue) {
      final draftMap = _asMap(draftValue);
      return RoundDraft(
        bidText: _asText(draftMap['bidText']),
        actualText: _asText(draftMap['actualText']),
      );
    }).toList();
  }).toList();
  if (drafts.length != rounds.length ||
      drafts.any((round) => round.length != players.length)) {
    throw const FormatException('Invalid saved draft state.');
  }

  final id = _asText(sessionMap['id']);
  final updatedAt = DateTime.tryParse(_asText(sessionMap['updatedAt']));
  if (id.isEmpty || updatedAt == null) {
    throw const FormatException('Invalid saved session metadata.');
  }
  final noEvenTotalBids = sessionMap.containsKey('noEvenTotalBids')
      ? _asBool(sessionMap['noEvenTotalBids'])
      : false;
  final trumpSuits = sessionMap.containsKey('trumpSuits')
      ? _asList(sessionMap['trumpSuits']).map(_asText).toList()
      : List<String>.filled(rounds.length, '');
  if (trumpSuits.length != rounds.length) {
    throw const FormatException('Invalid saved trump-suit state.');
  }

  return GameSession(
    id: id,
    updatedAt: updatedAt,
    noEvenTotalBids: noEvenTotalBids,
    trumpSuits: trumpSuits,
    game: Game(
      players: players,
      rounds: rounds,
      currentRound: currentRound,
      dealerIndex: dealerIndex,
      totals: totals,
    ),
    drafts: drafts,
  );
}

Map<String, dynamic> _asMap(Object? value) {
  if (value is Map<String, dynamic>) {
    return value;
  }
  if (value is Map<dynamic, dynamic>) {
    return Map<String, dynamic>.from(value);
  }
  throw const FormatException('Invalid saved game data.');
}

List<Object?> _asList(Object? value) {
  if (value is List<dynamic>) {
    return List<Object?>.from(value);
  }
  throw const FormatException('Invalid saved game list.');
}

int _asInt(Object? value) {
  if (value is int) {
    return value;
  }
  throw const FormatException('Invalid saved game number.');
}

String _asText(Object? value) {
  if (value is String) {
    return value;
  }
  throw const FormatException('Invalid saved game text.');
}

bool _asBool(Object? value) {
  if (value is bool) {
    return value;
  }
  throw const FormatException('Invalid saved game boolean.');
}
