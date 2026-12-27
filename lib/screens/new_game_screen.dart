import 'package:material_ui/material_ui.dart';

import '../models/game_session.dart';
import '../services/game_setup.dart';
import '../services/game_storage.dart';
import 'scoring_screen.dart';

class NewGameScreen extends StatefulWidget {
  final GameStorage? storage;

  const NewGameScreen({super.key, this.storage});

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

  int _playerCount = 3;
  int _dealerIndex = 0;
  bool _noEvenTotalBids = false;
  bool _isStarting = false;
  String? _startError;

  @override
  void dispose() {
    for (final controller in _nameControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _changePlayerCount(int? count) {
    if (count == null) {
      return;
    }
    setState(() {
      _playerCount = count;
      if (_dealerIndex >= count) {
        _dealerIndex = 0;
      }
    });
  }

  void _changeDealer(int? value) {
    if (value != null) {
      setState(() => _dealerIndex = value);
    }
  }

  String _playerName(int index) {
    final name = _nameControllers[index].text.trim();
    return name.isEmpty ? 'Player ${index + 1}' : name;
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
      setState(() => _isStarting = true);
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
    setState(() {
      _isStarting = false;
      _startError = null;
    });
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) =>
            ScoringScreen(game: game, session: session, storage: storage),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final roundCount = roundCountForPlayerCount(_playerCount);

    return Scaffold(
      appBar: AppBar(title: const Text('New Game')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Create a game',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 24),
                    DropdownButtonFormField<int>(
                      initialValue: _playerCount,
                      decoration: const InputDecoration(
                        labelText: 'Number of players',
                      ),
                      items: _playerCounts
                          .map(
                            (count) => DropdownMenuItem<int>(
                              value: count,
                              child: Text('$count players'),
                            ),
                          )
                          .toList(),
                      onChanged: _isStarting ? null : _changePlayerCount,
                    ),
                    const SizedBox(height: 12),
                    Text('Game length: $roundCount rounds'),
                    const SizedBox(height: 24),
                    ...List.generate(_playerCount, (index) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: TextFormField(
                          controller: _nameControllers[index],
                          enabled: !_isStarting,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            labelText: 'Player ${index + 1} name',
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Enter a player name';
                            }
                            return null;
                          },
                        ),
                      );
                    }),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      initialValue: _dealerIndex,
                      decoration: const InputDecoration(
                        labelText: 'Starting dealer (optional)',
                        helperText: 'Defaults to the first player.',
                      ),
                      items: List.generate(_playerCount, (index) {
                        return DropdownMenuItem<int>(
                          value: index,
                          child: Text(_playerName(index)),
                        );
                      }),
                      onChanged: _isStarting ? null : _changeDealer,
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      key: const Key('no-even-bids'),
                      title: const Text('No even total bids'),
                      subtitle: const Text(
                        'Warn when all bids in a round add up to an even number.',
                      ),
                      value: _noEvenTotalBids,
                      onChanged: _isStarting
                          ? null
                          : (value) => setState(() => _noEvenTotalBids = value),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _isStarting ? null : _startGame,
                      child: Text(_isStarting ? 'Starting…' : 'Start Game'),
                    ),
                    if (_startError != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _startError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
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
