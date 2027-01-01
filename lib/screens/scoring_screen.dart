import 'package:material_ui/material_ui.dart';

import '../models/game.dart';
import '../models/game_session.dart';
import '../models/player.dart';
import '../models/round_draft.dart';
import '../services/game_storage.dart';
import '../services/game_updates.dart';
import '../services/round_drafts.dart';
import '../services/standings.dart';
import '../theme/app_colors.dart';
import '../widgets/animated_score_text.dart';
import '../widgets/app_info.dart';
import '../widgets/info_banner.dart';
import '../widgets/keep_screen_on.dart';
import '../widgets/number_stepper_field.dart';
import '../widgets/player_avatar.dart';
import '../widgets/standings_list.dart';
import '../widgets/trump_picker.dart';
import 'results_screen.dart';
import 'score_sheet_screen.dart';

enum _ScoringMenuAction { toggleNoEvenBids, rules }

/// The main round-entry screen for an initialized game.
///
/// Every change is auto-saved. Drafts are the source of truth for what the
/// player sees; a round is committed to the [Game] once it is complete and
/// valid, so stored totals always match the visible score sheet.
class ScoringScreen extends StatefulWidget {
  final Game game;
  final GameSession? session;
  final GameStorage? storage;

  const ScoringScreen({
    super.key,
    required this.game,
    this.session,
    this.storage,
  });

  @override
  State<ScoringScreen> createState() => _ScoringScreenState();
}

class _ScoringScreenState extends State<ScoringScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late GameSession _session;
  late Game _game;
  late List<List<RoundDraft>> _drafts;
  bool _showIncompleteWarning = false;
  bool _showActualTotalWarning = false;
  bool _isFinishing = false;
  bool _completed = false;
  String? _persistenceError;

  @override
  void initState() {
    super.initState();
    _session = widget.session ?? GameSession.fromGame(widget.game);
    _game = _session.game;
    _drafts = _session.drafts
        .map((round) => List<RoundDraft>.from(round))
        .toList();
    _scheduleSave();
  }

  bool get _inputsEnabled => !_isFinishing && !_completed;

  GameSession _sessionFor(Game game) {
    return GameSession(
      id: _session.id,
      updatedAt: _session.updatedAt,
      game: game,
      drafts: _drafts,
      noEvenTotalBids: _session.noEvenTotalBids,
      trumpSuits: _session.trumpSuits,
    );
  }

  void _scheduleSave() {
    if (!_inputsEnabled || widget.storage == null) {
      return;
    }
    _saveSession(_sessionFor(_game));
  }

  Future<void> _saveSession(GameSession session) async {
    final storage = widget.storage;
    if (!_inputsEnabled || storage == null) {
      return;
    }
    try {
      await storage.saveCurrentGame(session);
      if (mounted && _persistenceError != null) {
        setState(() => _persistenceError = null);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _persistenceError =
              'Could not save the latest changes. Try again.',
        );
      }
    }
  }

  void _clearFeedback() {
    _showIncompleteWarning = false;
    _showActualTotalWarning = false;
    _persistenceError = null;
  }

  void _updateDraft(int playerIndex, RoundDraft draft) {
    if (!_inputsEnabled) {
      return;
    }
    setState(() {
      _drafts[_game.currentRound][playerIndex] = draft;
      _clearFeedback();
    });
    _scheduleSave();
  }

  void _updateTrumpNote(String value) {
    if (!_inputsEnabled) {
      return;
    }
    final notes = List<String>.from(_session.trumpSuits);
    notes[_game.currentRound] = value;
    setState(() {
      _session = _session.copyWith(trumpSuits: notes);
      _persistenceError = null;
    });
    _scheduleSave();
  }

  void _setNoEvenTotalBids(bool value) {
    if (!_inputsEnabled) {
      return;
    }
    setState(() {
      _session = _session.copyWith(noEvenTotalBids: value);
      _persistenceError = null;
    });
    _scheduleSave();
  }

  /// Commits a round when its drafts are valid, or clears a stale commit.
  Game _syncRound(Game game, int roundIndex) {
    final entries = completedEntries(_drafts[roundIndex], roundIndex);
    if (entries != null) {
      return recordRound(game, roundIndex, entries);
    }
    if (game.rounds[roundIndex].isNotEmpty) {
      return clearRound(game, roundIndex);
    }
    return game;
  }

  void _moveTo(Game game, int roundIndex) {
    final moved = moveToRound(game, roundIndex);
    setState(() {
      _game = moved;
      _session = _sessionFor(moved);
      _clearFeedback();
    });
    _scheduleSave();
  }

  /// Validates the visible round and shows feedback when it is not ready.
  bool _validateCurrentRound() {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      setState(() => _showIncompleteWarning = true);
      return false;
    }
    final roundIndex = _game.currentRound;
    if (completedEntries(_drafts[roundIndex], roundIndex) == null) {
      setState(() => _showActualTotalWarning = true);
      return false;
    }
    return true;
  }

  Future<void> _nextRound() async {
    if (!_inputsEnabled || !_validateCurrentRound()) {
      return;
    }
    final roundIndex = _game.currentRound;
    final updatedGame = _syncRound(_game, roundIndex);
    if (roundIndex == _game.rounds.length - 1) {
      await _finishGame(updatedGame);
      return;
    }
    _moveTo(updatedGame, roundIndex + 1);
  }

  void _previousRound() {
    final roundIndex = _game.currentRound;
    if (!_inputsEnabled || roundIndex == 0) {
      return;
    }
    _moveTo(_syncRound(_game, roundIndex), roundIndex - 1);
  }

  void _jumpToRound(int target) {
    final current = _game.currentRound;
    if (!_inputsEnabled || target == current) {
      return;
    }
    if (target < current) {
      _moveTo(_syncRound(_game, current), target);
      return;
    }
    var game = _game;
    for (var roundIndex = current; roundIndex < target; roundIndex++) {
      final entries = completedEntries(_drafts[roundIndex], roundIndex);
      if (entries == null) {
        // Never skip past a round that still needs input.
        if (roundIndex != current) {
          _moveTo(game, roundIndex);
        }
        return;
      }
      game = recordRound(game, roundIndex, entries);
    }
    _moveTo(game, target);
  }

  Future<void> _finishGame(Game finishedGame) async {
    final finishedSession = _sessionFor(finishedGame);
    final storage = widget.storage;
    setState(() => _isFinishing = true);
    if (storage != null) {
      try {
        // completeGame writes the final session and archives it in one step.
        await storage.completeGame(finishedSession);
      } catch (_) {
        if (mounted) {
          setState(() {
            _isFinishing = false;
            _persistenceError = 'Could not finish saving the game. Try again.';
          });
        }
        return;
      }
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _game = finishedGame;
      _session = finishedSession;
      _isFinishing = false;
      _completed = true;
      _clearFeedback();
    });
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (context) => ResultsScreen(
          game: finishedGame,
          session: finishedSession,
          storage: storage,
        ),
      ),
    );
  }

  Future<void> _openScoreSheet() async {
    final current = _game.currentRound;
    final furthest = firstOpenRound(_drafts);
    final selected = await Navigator.of(context).push<int>(
      MaterialPageRoute<int>(
        builder: (context) => ScoreSheetScreen(
          players: _game.players,
          drafts: _drafts.map((round) => List.of(round)).toList(),
          trumpSuits: _session.trumpSuits,
          currentRound: current,
          selectableThrough: _inputsEnabled
              ? (furthest > current ? furthest : current)
              : null,
        ),
      ),
    );
    if (selected != null && mounted) {
      _jumpToRound(selected);
    }
  }

  void _onMenuSelected(_ScoringMenuAction action) {
    switch (action) {
      case _ScoringMenuAction.toggleNoEvenBids:
        _setNoEvenTotalBids(!_session.noEvenTotalBids);
      case _ScoringMenuAction.rules:
        showScoringRulesSheet(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final players = _game.players;
    final roundIndex = _game.currentRound;
    final roundCount = _game.rounds.length;
    final maxTricks = maxTricksForRound(roundIndex);
    final dealerIndex = _game.dealerIndex;
    final firstBidderIndex = (dealerIndex + 1) % players.length;
    final roundDrafts = _drafts[roundIndex];
    final progress = RoundProgress.fromDrafts(roundDrafts, roundIndex);
    final totals = totalsFromDrafts(_drafts, players.length);
    final runningTotals = totalsFromDrafts(
      _drafts,
      players.length,
      throughRound: roundIndex,
    );
    final standings = calculateStandings(players, totals);
    final isLastRound = roundIndex == roundCount - 1;
    final forbiddenBid = _session.noEvenTotalBids
        ? forbiddenDealerBid(roundDrafts, dealerIndex, roundIndex)
        : null;
    final seatIndexById = <String, int>{
      for (var index = 0; index < players.length; index++)
        players[index].id: index,
    };

    return KeepScreenOn(
      child: PopScope<void>(
        canPop: !_isFinishing,
        child: Scaffold(
          appBar: AppBar(
            title: Text(
              'Round ${roundIndex + 1} of $roundCount',
              key: const ValueKey('round-header'),
            ),
            actions: [
              IconButton(
                key: const ValueKey('open-score-sheet'),
                tooltip: 'Score sheet',
                icon: const Icon(Icons.table_chart_outlined),
                onPressed: _openScoreSheet,
              ),
              PopupMenuButton<_ScoringMenuAction>(
                key: const ValueKey('scoring-menu'),
                tooltip: 'More options',
                onSelected: _onMenuSelected,
                itemBuilder: (context) => [
                  CheckedPopupMenuItem<_ScoringMenuAction>(
                    key: const ValueKey('no-even-bids-scoring'),
                    value: _ScoringMenuAction.toggleNoEvenBids,
                    checked: _session.noEvenTotalBids,
                    enabled: _inputsEnabled,
                    child: const Text("Bids can't match tricks"),
                  ),
                  const PopupMenuItem<_ScoringMenuAction>(
                    value: _ScoringMenuAction.rules,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.menu_book_outlined),
                      title: Text('Scoring rules'),
                    ),
                  ),
                ],
              ),
            ],
            bottom: _RoundHeader(
              roundIndex: roundIndex,
              roundCount: roundCount,
              dealerName: players[dealerIndex].name,
              progress: progress,
              ruleActive: _session.noEvenTotalBids,
            ),
          ),
          body: SafeArea(
            bottom: false,
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: SingleChildScrollView(
                key: const ValueKey('round-content-scroll'),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TrumpPicker(
                          key: ValueKey('trump-picker-$roundIndex'),
                          roundIndex: roundIndex,
                          value: _session.trumpSuits[roundIndex],
                          enabled: _inputsEnabled,
                          onChanged: _updateTrumpNote,
                        ),
                        const SizedBox(height: 16),
                        for (
                          var playerIndex = 0;
                          playerIndex < players.length;
                          playerIndex++
                        ) ...[
                          _PlayerRoundCard(
                            key: ValueKey(
                              'round-$roundIndex-${players[playerIndex].id}',
                            ),
                            roundIndex: roundIndex,
                            seatIndex: playerIndex,
                            player: players[playerIndex],
                            draft: roundDrafts[playerIndex],
                            maxTricks: maxTricks,
                            roundScore: scoreForDraft(
                              roundDrafts[playerIndex],
                              maxTricks,
                            ),
                            runningTotal: runningTotals[playerIndex],
                            isDealer: playerIndex == dealerIndex,
                            bidsFirst: playerIndex == firstBidderIndex,
                            forbiddenBid: playerIndex == dealerIndex
                                ? forbiddenBid
                                : null,
                            enabled: _inputsEnabled,
                            onChanged: (draft) =>
                                _updateDraft(playerIndex, draft),
                          ),
                          const SizedBox(height: 12),
                        ],
                        const SizedBox(height: 4),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  child: Text(
                                    'Standings',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                StandingsList(
                                  standings: standings,
                                  seatIndexById: seatIndexById,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          bottomNavigationBar: _buildActionBar(
            context,
            roundIndex: roundIndex,
            isLastRound: isLastRound,
            maxTricks: maxTricks,
            progress: progress,
          ),
        ),
      ),
    );
  }

  Widget _buildActionBar(
    BuildContext context, {
    required int roundIndex,
    required bool isLastRound,
    required int maxTricks,
    required RoundProgress progress,
  }) {
    final banners = <Widget>[
      if (_persistenceError != null)
        InfoBanner(
          tone: BannerTone.error,
          message: _persistenceError!,
          action: TextButton(
            key: const ValueKey('retry-save'),
            onPressed: _inputsEnabled ? _scheduleSave : null,
            child: const Text('Retry'),
          ),
        ),
      if (_showIncompleteWarning)
        const InfoBanner(
          tone: BannerTone.error,
          textKey: ValueKey('incomplete-warning'),
          message: 'Enter a valid bid and tricks for every player.',
        ),
      if (_showActualTotalWarning)
        InfoBanner(
          tone: BannerTone.error,
          textKey: const ValueKey('actual-total-warning'),
          message:
              'Tricks must add up to $maxTricks (the cards dealt). '
              'Entered: ${progress.trickTotal}.',
        ),
      if (_session.noEvenTotalBids && progress.bidsMatchTricks)
        InfoBanner(
          tone: BannerTone.warning,
          textKey: const ValueKey('even-bids-warning'),
          message:
              "Bids add up to $maxTricks, but with this rule they can't "
              'match the tricks. The dealer should change their bid.',
        ),
    ];

    return Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final banner in banners) ...[
                    banner,
                    const SizedBox(height: 8),
                  ],
                  Row(
                    children: [
                      Expanded(
                        flex: 5,
                        child: OutlinedButton(
                          key: const ValueKey('previous-round'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          onPressed: roundIndex == 0 || !_inputsEnabled
                              ? null
                              : _previousRound,
                          child: const _OneLineButtonLabel(
                            icon: Icons.chevron_left,
                            label: 'Previous',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 6,
                        child: FilledButton(
                          key: const ValueKey('next-round'),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          onPressed: _inputsEnabled ? _nextRound : null,
                          child: _OneLineButtonLabel(
                            icon: isLastRound
                                ? Icons.flag_outlined
                                : Icons.chevron_right,
                            label: _isFinishing
                                ? 'Saving…'
                                : _completed
                                ? 'Completed'
                                : isLastRound
                                ? 'Finish game'
                                : 'Next round',
                            iconAtEnd: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Icon plus label that stays on one line, shrinking the label if the button
/// is narrower than the words.
class _OneLineButtonLabel extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool iconAtEnd;

  const _OneLineButtonLabel({
    required this.icon,
    required this.label,
    this.iconAtEnd = false,
  });

  @override
  Widget build(BuildContext context) {
    final iconWidget = Icon(icon);
    final text = Flexible(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.center,
        child: Text(label, maxLines: 1, softWrap: false),
      ),
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (!iconAtEnd) ...[iconWidget, const SizedBox(width: 4)],
        text,
        if (iconAtEnd) ...[const SizedBox(width: 4), iconWidget],
      ],
    );
  }
}

/// Pinned round context under the app bar: progress, dealer, and live sums.
class _RoundHeader extends StatelessWidget implements PreferredSizeWidget {
  final int roundIndex;
  final int roundCount;
  final String dealerName;
  final RoundProgress progress;
  final bool ruleActive;

  const _RoundHeader({
    required this.roundIndex,
    required this.roundCount,
    required this.dealerName,
    required this.progress,
    required this.ruleActive,
  });

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);
    final maxTricks = progress.maxTricks;
    final difference = progress.bidDifference;

    var bidLabel = 'Bids ${progress.bidTotal}/$maxTricks';
    Color? bidColor;
    if (progress.allBidsEntered) {
      if (difference > 0) {
        bidLabel += ' · over by $difference';
      } else if (difference < 0) {
        bidLabel += ' · under by ${-difference}';
      } else {
        bidLabel += ' · even';
        bidColor = ruleActive ? scheme.error : null;
      }
    }

    Color? trickColor;
    if (progress.trickTotal > maxTricks) {
      trickColor = scheme.error;
    } else if (progress.allTricksEntered && progress.trickTotal == maxTricks) {
      trickColor = colors.success;
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Column(
        children: [
          Semantics(
            label: 'Game progress',
            value: 'Round ${roundIndex + 1} of $roundCount',
            child: ClipRRect(
              borderRadius: const BorderRadius.all(Radius.circular(4)),
              child: LinearProgressIndicator(
                value: (roundIndex + 1) / roundCount,
                minHeight: 6,
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 32,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _HeaderChip(
                    icon: Icons.back_hand_outlined,
                    label: 'Dealer: $dealerName',
                    textKey: const ValueKey('dealer'),
                  ),
                  _HeaderChip(
                    icon: Icons.style_outlined,
                    label: maxTricks == 1
                        ? '1 card each'
                        : '$maxTricks cards each',
                    textKey: const ValueKey('cards-per-player'),
                  ),
                  _HeaderChip(
                    icon: Icons.record_voice_over_outlined,
                    label: bidLabel,
                    textKey: const ValueKey('bid-summary'),
                    color: bidColor,
                  ),
                  _HeaderChip(
                    icon: Icons.emoji_events_outlined,
                    label: 'Tricks ${progress.trickTotal}/$maxTricks',
                    textKey: const ValueKey('trick-summary'),
                    color: trickColor,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Key textKey;
  final Color? color;

  const _HeaderChip({
    required this.icon,
    required this.label,
    required this.textKey,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foreground = color ?? theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHigh,
          borderRadius: const BorderRadius.all(Radius.circular(16)),
          border: color == null
              ? null
              : Border.all(color: color!.withValues(alpha: 0.6)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: foreground),
              const SizedBox(width: 6),
              AnimatedScoreText(
                label,
                textKey: textKey,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: foreground,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Edits one player's bid and tricks for the visible round.
class _PlayerRoundCard extends StatefulWidget {
  final int roundIndex;
  final int seatIndex;
  final Player player;
  final RoundDraft draft;
  final int maxTricks;
  final int? roundScore;
  final int runningTotal;
  final bool isDealer;
  final bool bidsFirst;
  final int? forbiddenBid;
  final bool enabled;
  final ValueChanged<RoundDraft> onChanged;

  const _PlayerRoundCard({
    super.key,
    required this.roundIndex,
    required this.seatIndex,
    required this.player,
    required this.draft,
    required this.maxTricks,
    required this.roundScore,
    required this.runningTotal,
    required this.isDealer,
    required this.bidsFirst,
    required this.forbiddenBid,
    required this.enabled,
    required this.onChanged,
  });

  @override
  State<_PlayerRoundCard> createState() => _PlayerRoundCardState();
}

class _PlayerRoundCardState extends State<_PlayerRoundCard> {
  late final TextEditingController _bidController;
  late final TextEditingController _actualController;

  @override
  void initState() {
    super.initState();
    _bidController = TextEditingController(text: widget.draft.bidText);
    _actualController = TextEditingController(text: widget.draft.actualText);
  }

  @override
  void dispose() {
    _bidController.dispose();
    _actualController.dispose();
    super.dispose();
  }

  void _notifyChanged() {
    widget.onChanged(
      RoundDraft(
        bidText: _bidController.text,
        actualText: _actualController.text,
      ),
    );
  }

  String? _validate(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Required';
    }
    final parsed = int.tryParse(text);
    if (parsed == null || parsed < 0) {
      return 'Numbers only';
    }
    if (parsed > widget.maxTricks) {
      return 'Max ${widget.maxTricks}';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final player = widget.player;
    final round = widget.roundIndex;
    final forbidden = widget.forbiddenBid;
    final bidIsForbidden = forbidden != null && widget.draft.bid == forbidden;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                PlayerAvatar(name: player.name, colorIndex: widget.seatIndex),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        player.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (widget.isDealer || widget.bidsFirst)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              if (widget.isDealer)
                                _RoleBadge(
                                  label: 'Dealer',
                                  icon: Icons.back_hand_outlined,
                                  background: scheme.tertiaryContainer,
                                  foreground: scheme.onTertiaryContainer,
                                ),
                              if (widget.bidsFirst)
                                _RoleBadge(
                                  label: 'Bids first',
                                  icon: Icons.looks_one_outlined,
                                  background: scheme.secondaryContainer,
                                  foreground: scheme.onSecondaryContainer,
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Scores shrink instead of overflowing at large text sizes.
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 170),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerEnd,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _ScorePill(
                          score: widget.roundScore,
                          textKey: ValueKey('round-score-$round-${player.id}'),
                        ),
                        const SizedBox(width: 10),
                        AnimatedScoreText(
                          'Total ${widget.runningTotal}',
                          textKey: ValueKey(
                            'running-total-$round-${player.id}',
                          ),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: NumberStepperField(
                    fieldKey: ValueKey('bid-$round-${player.id}'),
                    controller: _bidController,
                    label: 'Bid',
                    semanticSubject: "${player.name}'s",
                    max: widget.maxTricks,
                    enabled: widget.enabled,
                    validator: _validate,
                    onChanged: (_) => _notifyChanged(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: NumberStepperField(
                    fieldKey: ValueKey('actual-$round-${player.id}'),
                    controller: _actualController,
                    label: 'Tricks',
                    semanticSubject: "${player.name}'s",
                    max: widget.maxTricks,
                    enabled: widget.enabled,
                    validator: _validate,
                    onChanged: (_) => _notifyChanged(),
                  ),
                ),
              ],
            ),
            if (forbidden != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  "Dealer can't bid $forbidden this round.",
                  key: ValueKey('forbidden-bid-$round'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: bidIsForbidden
                        ? scheme.error
                        : scheme.onSurfaceVariant,
                    fontWeight: bidIsForbidden ? FontWeight.w700 : null,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;

  const _RoleBadge({
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.all(Radius.circular(8)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: foreground),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: foreground, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScorePill extends StatelessWidget {
  final int? score;
  final Key textKey;

  const _ScorePill({required this.score, required this.textKey});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = AppColors.of(context);
    final value = score;
    final (background, foreground) = value == null
        ? (scheme.surfaceContainerHighest, scheme.onSurfaceVariant)
        : value > 0
        ? (colors.successContainer, colors.onSuccessContainer)
        : (scheme.errorContainer, scheme.onErrorContainer);
    final text = value == null
        ? '—'
        : value > 0
        ? '+$value'
        : '$value';
    return Tooltip(
      message: 'Round score',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: background,
          borderRadius: const BorderRadius.all(Radius.circular(12)),
        ),
        child: AnimatedScoreText(
          text,
          textKey: textKey,
          style: theme.textTheme.labelLarge?.copyWith(
            color: foreground,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}
