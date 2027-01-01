import 'package:material_ui/material_ui.dart';

import '../models/player.dart';
import '../models/round_draft.dart';
import '../models/trump_suit.dart';
import '../services/game_updates.dart';
import '../services/round_drafts.dart';
import '../theme/app_colors.dart';
import '../widgets/player_avatar.dart';

/// The classic paper score pad: one row per round, one column per player.
///
/// When [selectableThrough] is set, tapping a round closes the sheet and
/// returns that round index so the caller can jump to it.
class ScoreSheetScreen extends StatelessWidget {
  final List<Player> players;
  final List<List<RoundDraft>> drafts;
  final List<String> trumpSuits;
  final int? currentRound;
  final int? selectableThrough;

  const ScoreSheetScreen({
    super.key,
    required this.players,
    required this.drafts,
    this.trumpSuits = const <String>[],
    this.currentRound,
    this.selectableThrough,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = AppColors.of(context);
    final numberStyle = theme.textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final detailStyle = theme.textTheme.bodySmall?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    final runningTotals = List<int>.filled(players.length, 0);
    final rows = <DataRow>[];
    for (var roundIndex = 0; roundIndex < drafts.length; roundIndex++) {
      final maxTricks = maxTricksForRound(roundIndex);
      final round = drafts[roundIndex];
      final selectable =
          selectableThrough != null && roundIndex <= selectableThrough!;
      final note = roundIndex < trumpSuits.length
          ? trumpSuits[roundIndex].trim()
          : '';
      final suit = TrumpSuit.fromNote(note);

      final cells = <DataCell>[
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${roundIndex + 1}',
                key: ValueKey('sheet-round-$roundIndex'),
                style: numberStyle,
              ),
              if (suit != null) ...[
                const SizedBox(width: 6),
                Text(
                  suit.symbol,
                  style: TextStyle(
                    color: suit.isRed ? colors.redSuit : scheme.onSurface,
                  ),
                ),
              ] else if (note.isNotEmpty) ...[
                const SizedBox(width: 6),
                Tooltip(
                  message: note,
                  child: Icon(
                    Icons.sticky_note_2_outlined,
                    size: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ];
      for (var playerIndex = 0; playerIndex < players.length; playerIndex++) {
        final draft = playerIndex < round.length
            ? round[playerIndex]
            : const RoundDraft();
        final score = scoreForDraft(draft, maxTricks);
        if (score != null) {
          runningTotals[playerIndex] += score;
        }
        final hasInput =
            draft.bidText.trim().isNotEmpty ||
            draft.actualText.trim().isNotEmpty;
        cells.add(
          DataCell(
            hasInput
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        score == null ? '—' : '${runningTotals[playerIndex]}',
                        style: numberStyle,
                      ),
                      Text(
                        '${_orDash(draft.bidText)}/${_orDash(draft.actualText)}'
                        '${score == null ? '' : '  ${score > 0 ? '+' : ''}$score'}',
                        style: detailStyle?.copyWith(
                          color: score == null
                              ? scheme.onSurfaceVariant
                              : score > 0
                              ? colors.success
                              : scheme.error,
                        ),
                      ),
                    ],
                  )
                : Text('·', style: TextStyle(color: scheme.outline)),
          ),
        );
      }
      rows.add(
        DataRow(
          selected: roundIndex == currentRound,
          onSelectChanged: selectable
              ? (_) => Navigator.of(context).pop(roundIndex)
              : null,
          cells: cells,
        ),
      );
    }

    final best = runningTotals.isEmpty
        ? 0
        : runningTotals.reduce((a, b) => a > b ? a : b);
    rows.add(
      DataRow(
        color: WidgetStatePropertyAll(scheme.secondaryContainer),
        cells: [
          DataCell(Text('Total', style: numberStyle)),
          for (var playerIndex = 0; playerIndex < players.length; playerIndex++)
            DataCell(
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (runningTotals[playerIndex] == best &&
                      drafts.isNotEmpty) ...[
                    Icon(Icons.emoji_events, size: 16, color: colors.gold),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    '${runningTotals[playerIndex]}',
                    key: ValueKey('sheet-total-${players[playerIndex].id}'),
                    style: numberStyle,
                  ),
                ],
              ),
            ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Score sheet')),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (selectableThrough != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Text(
                  'Tap a round to jump to it. Each cell shows the running '
                  'total and bid/tricks.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            Expanded(
              child: SingleChildScrollView(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: DataTable(
                    showCheckboxColumn: false,
                    columnSpacing: 20,
                    horizontalMargin: 12,
                    dataRowMinHeight: 52,
                    dataRowMaxHeight: 60,
                    headingRowHeight: 64,
                    columns: [
                      const DataColumn(label: Text('Rd')),
                      for (var index = 0; index < players.length; index++)
                        DataColumn(
                          numeric: true,
                          label: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              PlayerAvatar(
                                name: players[index].name,
                                colorIndex: index,
                                radius: 12,
                              ),
                              const SizedBox(height: 4),
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 96),
                                child: Text(
                                  players[index].name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    rows: rows,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _orDash(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? '–' : trimmed;
  }
}
