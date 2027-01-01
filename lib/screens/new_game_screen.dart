import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/game_session.dart';
import '../services/game_setup.dart';
import '../services/game_storage.dart';
import '../widgets/info_banner.dart';
import '../widgets/player_avatar.dart';
import 'scoring_screen.dart';

/// Sets up players, the starting dealer, and optional rules for a new game.
class NewGameScreen extends StatefulWidget {
  static const int maxNameLength = 20;

  final GameStorage? storage;

  /// Prefills the form, e.g. for a rematch with the same players.
  final List<String>? initialPlayerNames;
  final bool initialNoEvenTotalBids;

  /// Names from the most recent game, offered as a one-tap shortcut.
  final List<String>? recentPlayerNames;

  const NewGameScreen({
    super.key,
    this.storage,
    this.initialPlayerNames,
    this.initialNoEvenTotalBids = false,
    this.recentPlayerNames,
  });

  @override
  State<NewGameScreen> createState() => _NewGameScreenState();
}

class _NewGameScreenState extends State<NewGameScreen> {
  static const List<int> _playerCounts = [3, 4, 5, 6];
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final List<TextEditingController> _nameControllers = List.generate(
    6,
    (_) => TextEditingController(),
  );
  final Random _random = Random();

  int _playerCount = 3;
  int _dealerIndex = 0;
  bool _noEvenTotalBids = false;
  bool _isStarting = false;
  String? _startError;

  @override
  void initState() {
    super.initState();
    _noEvenTotalBids = widget.initialNoEvenTotalBids;
    final initial = widget.initialPlayerNames;
    if (initial != null && initial.isNotEmpty) {
      _fillNames(initial);
    }
  }

  @override
  void dispose() {
    for (final controller in _nameControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _fillNames(List<String> names) {
    final usable = names.take(_playerCounts.last).toList();
    for (var index = 0; index < _nameControllers.length; index++) {
      _nameControllers[index].text = index < usable.length ? usable[index] : '';
    }
    _playerCount = usable.length.clamp(_playerCounts.first, _playerCounts.last);
    if (_dealerIndex >= _playerCount) {
      _dealerIndex = 0;
    }
  }

  void _reuseRecentPlayers() {
    final recent = widget.recentPlayerNames;
    if (recent == null) {
      return;
    }
    setState(() {
      _fillNames(recent);
      _startError = null;
    });
  }

  void _changePlayerCount(int count) {
    setState(() {
      _playerCount = count;
      if (_dealerIndex >= count) {
        _dealerIndex = 0;
      }
    });
  }

  void _pickRandomDealer() {
    HapticFeedback.selectionClick();
    final picked = _random.nextInt(_playerCount);
    setState(() => _dealerIndex = picked);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('${_playerName(picked)} deals first.')),
      );
  }

  String _playerName(int index) {
    final name = _nameControllers[index].text.trim();
    return name.isEmpty ? 'Player ${index + 1}' : name;
  }

  String? _validateName(int index, String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) {
      return 'Enter a player name';
    }
    final normalized = name.toLowerCase();
    for (var other = 0; other < index; other++) {
      if (_nameControllers[other].text.trim().toLowerCase() == normalized) {
        return 'Each player needs a different name';
      }
    }
    return null;
  }

  Future<void> _startGame() async {
    if (_isStarting) {
      return;
    }
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    final names = _nameControllers
        .take(_playerCount)
        .map((controller) => controller.text)
        .toList();
    final game = createGame(playerNames: names, dealerIndex: _dealerIndex);
    final session = GameSession.fromGame(
      game,
      noEvenTotalBids: _noEvenTotalBids,
    );
    final storage = widget.storage;

    if (storage != null) {
      setState(() {
        _isStarting = true;
        _startError = null;
      });
      try {
        await storage.startNewGame(session);
      } catch (_) {
        if (mounted) {
          setState(() {
            _isStarting = false;
            _startError = 'Could not save the new game. Try again.';
          });
        }
        return;
      }
    }

    if (!mounted) {
      return;
    }
    // Replace the setup form so Back from scoring returns home instead of to
    // a stale form that could start a duplicate game.
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (context) =>
            ScoringScreen(game: game, session: session, storage: storage),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final roundCount = roundCountForPlayerCount(_playerCount);
    final recent = widget.recentPlayerNames;
    final enabled = !_isStarting;

    Widget sectionTitle(String text) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('New game')),
      body: SafeArea(
        bottom: false,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    sectionTitle('Players'),
                    SegmentedButton<int>(
                      key: const ValueKey('player-count'),
                      showSelectedIcon: false,
                      segments: [
                        for (final count in _playerCounts)
                          ButtonSegment<int>(
                            value: count,
                            label: Text('$count'),
                            tooltip: '$count players',
                          ),
                      ],
                      selected: {_playerCount},
                      onSelectionChanged: enabled
                          ? (selection) => _changePlayerCount(selection.first)
                          : null,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Game length: $roundCount rounds. Enter names in '
                      'seating order, clockwise.',
                      key: const ValueKey('game-length'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (recent != null && recent.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          key: const ValueKey('reuse-players'),
                          onPressed: enabled ? _reuseRecentPlayers : null,
                          icon: const Icon(Icons.history),
                          label: const Text('Same players as last game'),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    for (var index = 0; index < _playerCount; index++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: PlayerAvatar(
                                name: _playerName(index),
                                colorIndex: index,
                                radius: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                key: ValueKey('player-name-$index'),
                                controller: _nameControllers[index],
                                enabled: enabled,
                                textCapitalization: TextCapitalization.words,
                                textInputAction: index == _playerCount - 1
                                    ? TextInputAction.done
                                    : TextInputAction.next,
                                inputFormatters: [
                                  LengthLimitingTextInputFormatter(
                                    NewGameScreen.maxNameLength,
                                  ),
                                ],
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  labelText: 'Player ${index + 1} name',
                                ),
                                validator: (value) =>
                                    _validateName(index, value),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 8),
                    sectionTitle('Starting dealer'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (var index = 0; index < _playerCount; index++)
                          ChoiceChip(
                            key: ValueKey('dealer-choice-$index'),
                            label: Text(_playerName(index)),
                            selected: _dealerIndex == index,
                            onSelected: enabled
                                ? (_) => setState(() => _dealerIndex = index)
                                : null,
                          ),
                        ActionChip(
                          key: const ValueKey('random-dealer'),
                          avatar: const Icon(Icons.casino_outlined, size: 18),
                          label: const Text('Random'),
                          onPressed: enabled ? _pickRandomDealer : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    sectionTitle('Optional rules'),
                    Card(
                      child: SwitchListTile(
                        key: const Key('no-even-bids'),
                        title: const Text("Bids can't match tricks"),
                        subtitle: const Text(
                          'Warn when the total of all bids equals the cards '
                          'dealt, so at least one player must miss. Official '
                          'variant for experienced players.',
                        ),
                        value: _noEvenTotalBids,
                        onChanged: enabled
                            ? (value) =>
                                  setState(() => _noEvenTotalBids = value)
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: Material(
        color: theme.colorScheme.surfaceContainer,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_startError != null) ...[
                      InfoBanner(tone: BannerTone.error, message: _startError!),
                      const SizedBox(height: 8),
                    ],
                    FilledButton.icon(
                      key: const ValueKey('start-game'),
                      onPressed: enabled ? _startGame : null,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(_isStarting ? 'Starting…' : 'Start game'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
