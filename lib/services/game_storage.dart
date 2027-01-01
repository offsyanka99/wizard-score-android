import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/game_library.dart';
import '../models/game_session.dart';
import 'game_json.dart';

/// A safe error that does not expose the contents of stored game data.
class GameStorageException implements Exception {
  final String message;

  const GameStorageException(this.message);

  @override
  String toString() => message;
}

/// Persists the current session and past games in shared preferences.
///
/// Writes are serialized so rapid draft updates cannot complete out of order.
class GameStorage {
  static const String preferencesKey = 'wizard_scorekeeper.library.v1';

  /// Where unreadable data is kept by [resetLibrary] so it is never destroyed.
  static const String backupKey = '$preferencesKey.backup';

  final SharedPreferences _preferences;
  final DateTime Function() _now;
  Future<void> _pendingWrite = Future<void>.value();

  GameStorage(this._preferences, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  /// Loads the library after any queued writes have finished.
  Future<GameLibrary> loadLibrary() async {
    await _pendingWrite;
    return _readLibrary();
  }

  /// Saves or updates the active session without changing past games.
  Future<void> saveCurrentGame(GameSession session) {
    return _enqueue(() async {
      final library = await _readLibrary();
      final updated = session.copyWith(updatedAt: _now());
      await _writeLibrary(
        GameLibrary(
          currentGame: updated,
          pastGames: library.pastGames
              .where((game) => game.id != updated.id)
              .toList(),
        ),
      );
    });
  }

  /// Replaces the active session, archiving the previous one if necessary.
  Future<void> startNewGame(GameSession session) {
    return _enqueue(() async {
      final library = await _readLibrary();
      final previous = library.currentGame;
      final current = session.copyWith(updatedAt: _now());
      final pastGames = <GameSession>[
        ?previous,
        ...library.pastGames.where(
          (game) => game.id != current.id && game.id != previous?.id,
        ),
      ];
      await _writeLibrary(
        GameLibrary(currentGame: current, pastGames: pastGames),
      );
    });
  }

  /// Atomically saves and archives a finished session, clearing the active game.
  Future<void> completeGame(GameSession session) {
    return _enqueue(() async {
      final library = await _readLibrary();
      final completed = session.copyWith(updatedAt: _now());
      final previousId = library.currentGame?.id;
      final pastGames = <GameSession>[
        completed,
        ...library.pastGames.where(
          (game) => game.id != completed.id && game.id != previousId,
        ),
      ];
      await _writeLibrary(GameLibrary(currentGame: null, pastGames: pastGames));
    });
  }

  /// Deletes one past game while leaving the active game untouched.
  Future<void> deletePastGame(String id) {
    return _enqueue(() async {
      final library = await _readLibrary();
      await _writeLibrary(
        GameLibrary(
          currentGame: library.currentGame,
          pastGames: library.pastGames.where((game) => game.id != id).toList(),
        ),
      );
    });
  }

  /// Moves the stored library aside so the app can start over after the saved
  /// data became unreadable. The raw data is kept under [backupKey].
  Future<void> resetLibrary() {
    return _enqueue(() async {
      try {
        final raw = _preferences.get(preferencesKey);
        if (raw is String) {
          await _preferences.setString(backupKey, raw);
        }
        await _preferences.remove(preferencesKey);
      } on Object {
        throw const GameStorageException('Could not reset saved games.');
      }
    });
  }

  Future<GameLibrary> _readLibrary() async {
    try {
      final source = _preferences.getString(preferencesKey);
      if (source == null) {
        return GameLibrary();
      }
      return decodeGameLibrary(source);
    } on Object {
      throw const GameStorageException('Saved games could not be read.');
    }
  }

  Future<void> _writeLibrary(GameLibrary library) async {
    try {
      final didSave = await _preferences.setString(
        preferencesKey,
        encodeGameLibrary(library),
      );
      if (!didSave) {
        throw const GameStorageException('Could not save games.');
      }
    } on GameStorageException {
      rethrow;
    } on Object {
      throw const GameStorageException('Could not save games.');
    }
  }

  Future<void> _enqueue(Future<void> Function() action) {
    final result = _pendingWrite.then((_) => action());
    _pendingWrite = result.catchError((_) {});
    return result;
  }
}
