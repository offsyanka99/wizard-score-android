import 'package:share_plus/share_plus.dart';

import '../models/game.dart';
import 'standings.dart';

typedef ShareTextHandler = Future<void> Function(String text);

/// Builds and shares a readable final-standings summary.
class ResultShare {
  const ResultShare();

  /// Creates text that is useful in a platform share sheet or a message.
  String buildText(
    Game game, {
    bool noEvenTotalBids = false,
    List<String> trumpSuits = const <String>[],
  }) {
    final standings = calculateStandingsForGame(game);
    final ranks = competitionRanks(standings);
    final winners = winnersOf(standings);
    final lines = <String>[
      'Wizard Scorekeeper',
      'Final standings:',
      '',
      for (var index = 0; index < standings.length; index++)
        '${ranks[index]}. ${standings[index].player.name}: '
            '${standings[index].score}',
    ];
    if (winners.isNotEmpty) {
      final names = winners.map((entry) => entry.player.name).join(', ');
      lines.addAll(<String>[
        '',
        winners.length == 1 ? 'Winner: $names' : 'Joint winners: $names',
      ]);
    }
    lines.add('Rounds played: ${game.rounds.length}');
    if (noEvenTotalBids) {
      lines.addAll(<String>[
        '',
        "Optional rule: total bids can't equal the tricks in a round.",
      ]);
    }
    final notes = <String>[];
    for (var round = 0; round < game.rounds.length; round++) {
      final note = round < trumpSuits.length ? trumpSuits[round].trim() : '';
      if (note.isNotEmpty) {
        notes.add('Round ${round + 1}: $note');
      }
    }
    if (notes.isNotEmpty) {
      lines.addAll(<String>['', 'Trump notes:', ...notes]);
    }
    return lines.join('\n');
  }

  /// Opens the operating system's share sheet with the supplied text.
  Future<void> shareText(String text) {
    return SharePlus.instance.share(
      ShareParams(text: text, subject: 'Wizard results'),
    );
  }
}
