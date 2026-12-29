import 'package:material_ui/material_ui.dart';

import '../models/game.dart';
import '../models/game_session.dart';
import '../models/player.dart';
import '../models/round_draft.dart';
import '../models/round_entry.dart';
import '../services/game_storage.dart';
import '../services/game_updates.dart';
import '../services/scoring_engine.dart';
import '../services/standings.dart';
import '../widgets/animated_score_text.dart';
import '../widgets/standings_list.dart';
import 'results_screen.dart';

/// The main round-entry screen for an initialized game.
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
  late final List<TextEditingController> _trumpControllers;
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
    _trumpControllers = List.generate(
      _game.rounds.length,
      (index) => TextEditingController(text: _session.trumpSuits[index]),
    );
    _scheduleSave();
  }

  @override
  void dispose() {
    for (final controller in _trumpControllers) {
      controller.dispose();
    }
    super.dispose();
  }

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

  GameSession _currentSession() => _sessionFor(_game);

  void _scheduleSave() {
    if (_isFinishing || _completed || widget.storage == null) {
      return;
    }
    _saveSession(_currentSession());
  }

  Future<void> _saveSession(GameSession session) async {
    final storage = widget.storage;
    if (_isFinishing || _completed || storage == null) {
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

  void _updateDraft(int playerIndex, RoundDraft draft) {
    if (_isFinishing || _completed) {
      return;
    }
    setState(() {
      _drafts[_game.currentRound][playerIndex] = draft;
      _showIncompleteWarning = false;
      _showActualTotalWarning = false;
      _persistenceError = null;
    });
    _scheduleSave();
  }

  void _updateTrumpNote(String value) {
    if (_isFinishing || _completed) {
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

  void _toggleNoEvenTotalBids(bool value) {
    if (_isFinishing || _completed) {
      return;
    }
    setState(() {
      _session = _session.copyWith(noEvenTotalBids: value);
      _persistenceError = null;
    });
    _scheduleSave();
  }

  bool get _hasEvenTotalBids {
    if (!_session.noEvenTotalBids) {
      return false;
    }
    var total = 0;
    for (final draft in _drafts[_game.currentRound]) {
      final bid = draft.bid;
      if (bid == null ||
          bid < 0 ||
          bid > maxTricksForRound(_game.currentRound)) {
        return false;
      }
      total += bid;
    }
    return total.isEven;
  }

  static int? _scoreForDraft(RoundDraft draft, int maxTricks) {
    final bid = draft.bid;
    final actual = draft.actual;
    if (bid == null ||
        actual == null ||
        bid < 0 ||
        actual < 0 ||
        bid > maxTricks ||
        actual > maxTricks) {
      return null;
    }
    return calculateRoundScore(bid, actual, maxTricks: maxTricks);
  }

  List<int> _totalsFromDrafts({int? throughRound}) {
    final totals = List<int>.filled(_game.players.length, 0);
    final lastRound = throughRound ?? _drafts.length - 1;
    for (var roundIndex = 0; roundIndex <= lastRound; roundIndex++) {
      final maxTricks = maxTricksForRound(roundIndex);
      for (
        var playerIndex = 0;
        playerIndex < _game.players.length;
        playerIndex++
      ) {
        final score = _scoreForDraft(
          _drafts[roundIndex][playerIndex],
          maxTricks,
        );
        if (score != null) {
          totals[playerIndex] += score;
        }
      }
    }
    return totals;
  }

  int? _actualTotalForRound(int roundIndex) {
    var total = 0;
    for (final draft in _drafts[roundIndex]) {
      final actual = draft.actual;
      if (actual == null) {
        return null;
      }
      total += actual;
    }
    return total;
  }

  List<RoundEntry> _entriesForRound(int roundIndex) {
    final maxTricks = maxTricksForRound(roundIndex);
    return List.generate(_game.players.length, (playerIndex) {
      final draft = _drafts[roundIndex][playerIndex];
      final bid = draft.bid;
      final actual = draft.actual;
      if (bid == null || actual == null) {
        throw StateError('Cannot commit an incomplete round');
      }
      return RoundEntry(
        bid: bid,
        actual: actual,
        roundScore: calculateRoundScore(bid, actual, maxTricks: maxTricks),
      );
    });
  }

  Future<void> _nextRound() async {
    if (_isFinishing || _completed) {
      return;
    }
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      setState(() => _showIncompleteWarning = true);
      return;
    }

    final roundIndex = _game.currentRound;
    final actualTotal = _actualTotalForRound(roundIndex);
    final expectedActualTotal = maxTricksForRound(roundIndex);
    if (actualTotal == null || actualTotal != expectedActualTotal) {
      setState(() => _showActualTotalWarning = true);
      return;
    }
    final updatedGame = recordRound(
      _game,
      roundIndex,
      _entriesForRound(roundIndex),
    );
    final updatedSession = _sessionFor(updatedGame);
    final storage = widget.storage;

    if (roundIndex == _game.rounds.length - 1) {
      setState(() => _isFinishing = true);
      if (storage != null) {
        try {
          // completeGame writes the final session and archives it in one operation.
          await storage.completeGame(updatedSession);
        } catch (_) {
          if (mounted) {
            setState(() {
              _isFinishing = false;
              _persistenceError =
                  'Could not finish saving the game. Try again.';
            });
          }
          return;
        }
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _game = updatedGame;
        _session = updatedSession;
        _showIncompleteWarning = false;
        _showActualTotalWarning = false;
        _isFinishing = false;
        _completed = true;
        _persistenceError = null;
      });
      _showResults();
      return;
    }

    final nextGame = moveToRound(updatedGame, roundIndex + 1);
    final nextSession = _sessionFor(nextGame);
    setState(() {
      _game = nextGame;
      _session = nextSession;
      _showIncompleteWarning = false;
      _showActualTotalWarning = false;
      _persistenceError = null;
    });
    _scheduleSave();
  }

  void _showResults() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => ResultsScreen(
          game: _game,
          session: _session,
          storage: widget.storage,
        ),
      ),
    );
  }

  void _previousRound() {
    if (_isFinishing || _completed || _game.currentRound == 0) {
      return;
    }
    final previousGame = moveToRound(_game, _game.currentRound - 1);
    final previousSession = _sessionFor(previousGame);
    setState(() {
      _game = previousGame;
      _session = previousSession;
      _showIncompleteWarning = false;
      _showActualTotalWarning = false;
      _persistenceError = null;
    });
    _scheduleSave();
  }

  @override
  Widget build(BuildContext context) {
    final currentRound = _game.currentRound;
    final maxTricks = maxTricksForRound(currentRound);
    final dealer = _game.players[_game.dealerIndex];
    final totals = _totalsFromDrafts();
    final runningTotals = _totalsFromDrafts(throughRound: currentRound);
    final standings = calculateStandings(_game.players, totals);
    final isLastRound = currentRound == _game.rounds.length - 1;
    final inputsEnabled = !_isFinishing && !_completed;

    return PopScope<void>(
      canPop: !_isFinishing,
      child: Scaffold(
        appBar: AppBar(title: const Text('Scoring')),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Round ${currentRound + 1} of ${_game.rounds.length}',
                      key: const ValueKey('round-header'),
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Dealer: ${dealer.name}',
                      key: const ValueKey('dealer'),
                    ),
                    Text('Cards per player: $maxTricks'),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: SingleChildScrollView(
                    key: const ValueKey('round-content-scroll'),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          key: ValueKey('trump-note-$currentRound'),
                          controller: _trumpControllers[currentRound],
                          enabled: inputsEnabled,
                          decoration: const InputDecoration(
                            labelText: 'Trump suit (optional)',
                            border: OutlineInputBorder(),
                          ),
                          onChanged: _updateTrumpNote,
                        ),
                        SwitchListTile(
                          key: const ValueKey('no-even-bids-scoring'),
                          title: const Text('No even total bids'),
                          value: _session.noEvenTotalBids,
                          onChanged: inputsEnabled
                              ? null
                              : _toggleNoEvenTotalBids,
                        ),
                        if (_hasEvenTotalBids) ...[
                          Text(
                            'Warning: total bids are even. Check the round before continuing.',
                            key: const ValueKey('even-bids-warning'),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (_showActualTotalWarning) ...[
                          Text(
                            'Actual tricks must add up to $maxTricks (the cards dealt).',
                            key: const ValueKey('actual-total-warning'),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        const SizedBox(height: 16),
                        ...List.generate(_game.players.length, (playerIndex) {
                          final player = _game.players[playerIndex];
                          final draft = _drafts[currentRound][playerIndex];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: _PlayerRoundEditor(
                              key: ValueKey('round-$currentRound-${player.id}'),
                              roundIndex: currentRound,
                              player: player,
                              draft: draft,
                              maxTricks: maxTricks,
                              roundScore: _scoreForDraft(draft, maxTricks),
                              runningTotal: runningTotals[playerIndex],
                              enabled: inputsEnabled,
                              onChanged: (updatedDraft) {
                                _updateDraft(playerIndex, updatedDraft);
                              },
                            ),
                          );
                        }),
                        if (_showIncompleteWarning) ...[
                          Text(
                            'Complete all bid and actual fields before continuing.',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (_completed) ...[
                          Text(
                            'Game completed. No further edits are allowed.',
                            key: const ValueKey('game-completed'),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            key: const ValueKey('view-completed-results'),
                            onPressed: _showResults,
                            child: const Text('View Results'),
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (_persistenceError != null) ...[
                          Text(
                            _persistenceError!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                          TextButton(
                            key: const ValueKey('retry-save'),
                            onPressed: _isFinishing || _completed
                                ? null
                                : _scheduleSave,
                            child: const Text('Retry save'),
                          ),
                          const SizedBox(height: 12),
                        ],
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                key: const ValueKey('previous-round'),
                                onPressed:
                                    currentRound == 0 ||
                                        _isFinishing ||
                                        _completed
                                    ? null
                                    : _previousRound,
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(52),
                                ),
                                child: const Text('Previous Round'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                key: const ValueKey('next-round'),
                                onPressed: _isFinishing || _completed
                                    ? null
                                    : _nextRound,
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(52),
                                ),
                                child: Text(
                                  _completed
                                      ? 'Completed'
                                      : _isFinishing
                                      ? 'Saving…'
                                      : isLastRound
                                      ? 'Finish Game'
                                      : 'Next Round',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Current standings',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        StandingsList(standings: standings),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Edits one player's bid and actual tricks for the visible round.
class _PlayerRoundEditor extends StatefulWidget {
  final int roundIndex;
  final Player player;
  final RoundDraft draft;
  final int maxTricks;
  final int? roundScore;
  final int runningTotal;
  final bool enabled;
  final ValueChanged<RoundDraft> onChanged;

  const _PlayerRoundEditor({
    super.key,
    required this.roundIndex,
    required this.player,
    required this.draft,
    required this.maxTricks,
    required this.roundScore,
    required this.runningTotal,
    required this.enabled,
    required this.onChanged,
  });

  @override
  State<_PlayerRoundEditor> createState() => _PlayerRoundEditorState();
}

class _PlayerRoundEditorState extends State<_PlayerRoundEditor> {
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

  Widget _buildInput({
    required TextEditingController controller,
    required String label,
    required String fieldKey,
  }) {
    return TextFormField(
      key: ValueKey(fieldKey),
      controller: controller,
      enabled: widget.enabled,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      validator: (value) {
        return _validateTrickValue(
          value,
          maxTricks: widget.maxTricks,
          label: label,
        );
      },
      onChanged: (_) => _notifyChanged(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.player.name,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildInput(
                    controller: _bidController,
                    label: 'Bid',
                    fieldKey: 'bid-${widget.roundIndex}-${widget.player.id}',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildInput(
                    controller: _actualController,
                    label: 'Actual',
                    fieldKey: 'actual-${widget.roundIndex}-${widget.player.id}',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: AnimatedScoreText(
                    'Round score: ${widget.roundScore ?? '—'}',
                    textKey: ValueKey(
                      'round-score-${widget.roundIndex}-${widget.player.id}',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AnimatedScoreText(
                    'Running total: ${widget.runningTotal}',
                    textKey: ValueKey(
                      'running-total-${widget.roundIndex}-${widget.player.id}',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String? _validateTrickValue(
  String? value, {
  required int maxTricks,
  required String label,
}) {
  if (value == null || value.trim().isEmpty) {
    return '$label is required';
  }
  final parsed = int.tryParse(value.trim());
  if (parsed == null || parsed < 0 || parsed > maxTricks) {
    return 'Enter a whole number from 0 to $maxTricks';
  }
  return null;
}
