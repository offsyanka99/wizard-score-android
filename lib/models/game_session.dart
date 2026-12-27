import 'game.dart';
import 'round_draft.dart';

/// A restorable game, its editable drafts, and optional round notes.
class GameSession {
  final String id;
  final DateTime updatedAt;
  final Game game;
  final List<List<RoundDraft>> drafts;
  final bool noEvenTotalBids;

  /// Trump-suit notes indexed by round; an empty string means no note.
  final List<String> trumpSuits;

  /// Whether every round has committed entries for every player.
  bool get isComplete {
    return game.rounds.isNotEmpty &&
        game.rounds.every((round) => round.length == game.players.length);
  }

  GameSession({
    required this.id,
    required this.updatedAt,
    required this.game,
    required List<List<RoundDraft>> drafts,
    this.noEvenTotalBids = false,
    List<String>? trumpSuits,
  }) : drafts = List.unmodifiable(
         drafts.map((round) => List<RoundDraft>.unmodifiable(round)),
       ),
       trumpSuits = List.unmodifiable(
         trumpSuits ?? List<String>.filled(game.rounds.length, ''),
       ) {
    if (this.trumpSuits.length != game.rounds.length) {
      throw ArgumentError.value(
        this.trumpSuits.length,
        'trumpSuits',
        'Must contain one note per round',
      );
    }
  }

  /// Creates a session with empty drafts for rounds that have no entries.
  factory GameSession.fromGame(
    Game game, {
    String? id,
    DateTime? updatedAt,
    bool noEvenTotalBids = false,
    List<String>? trumpSuits,
  }) {
    final timestamp = updatedAt ?? DateTime.now();
    return GameSession(
      id: id ?? timestamp.microsecondsSinceEpoch.toString(),
      updatedAt: timestamp,
      game: game,
      noEvenTotalBids: noEvenTotalBids,
      trumpSuits: trumpSuits,
      drafts: List.generate(game.rounds.length, (roundIndex) {
        final round = game.rounds[roundIndex];
        return List.generate(game.players.length, (playerIndex) {
          final entry = playerIndex < round.length ? round[playerIndex] : null;
          return RoundDraft(
            bidText: entry == null ? '' : entry.bid.toString(),
            actualText: entry == null ? '' : entry.actual.toString(),
          );
        });
      }),
    );
  }

  GameSession copyWith({
    Game? game,
    List<List<RoundDraft>>? drafts,
    DateTime? updatedAt,
    bool? noEvenTotalBids,
    List<String>? trumpSuits,
  }) {
    return GameSession(
      id: id,
      updatedAt: updatedAt ?? this.updatedAt,
      game: game ?? this.game,
      drafts: drafts ?? this.drafts,
      noEvenTotalBids: noEvenTotalBids ?? this.noEvenTotalBids,
      trumpSuits: trumpSuits ?? this.trumpSuits,
    );
  }
}
