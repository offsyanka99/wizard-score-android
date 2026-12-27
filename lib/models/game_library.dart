import 'game_session.dart';

/// The persisted current game and the games that are no longer active.
class GameLibrary {
  final GameSession? currentGame;
  final List<GameSession> pastGames;

  GameLibrary({
    this.currentGame,
    List<GameSession> pastGames = const <GameSession>[],
  }) : pastGames = List.unmodifiable(pastGames);
}
