import 'package:share_plus/share_plus.dart';

import '../models/game.dart';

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
    final lines = <String>['Wizard Scorekeeper', 'Final standings:', ''];
    final players = game.players;
    final totals = game.totals;
    final order = List<int>.generate(players.length, (index) => index)
      ..sort((first, second) {
        final scoreComparison = totals[second].compareTo(totals[first]);
        return scoreComparison != 0
            ? scoreComparison
            : players[first].name.compareTo(players[second].name);
      });
    for (final index in order) {
      lines.add('${players[index].name}: ${totals[index]}');
    }
    if (noEvenTotalBids) {
      lines.addAll(<String>['', 'Optional rule: no even total bids.']);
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
    return SharePlus.instance.share(ShareParams(text: text));
  }
}
