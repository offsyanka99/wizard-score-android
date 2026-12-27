import 'player.dart';

/// A player and their score in a standings list.
class PlayerScore {
  final Player player;
  final int score;

  const PlayerScore({required this.player, required this.score});
}
