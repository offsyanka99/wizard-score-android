import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/trump_suit.dart';
import '../theme/app_colors.dart';

/// One-tap trump selection with a free-text fallback for custom decks.
class TrumpPicker extends StatefulWidget {
  final int roundIndex;
  final String value;
  final bool enabled;
  final ValueChanged<String> onChanged;

  const TrumpPicker({
    super.key,
    required this.roundIndex,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  @override
  State<TrumpPicker> createState() => _TrumpPickerState();
}

class _TrumpPickerState extends State<TrumpPicker> {
  late final TextEditingController _customController;
  late bool _showCustom;

  @override
  void initState() {
    super.initState();
    final note = widget.value.trim();
    _showCustom = note.isNotEmpty && TrumpSuit.fromNote(note) == null;
    _customController = TextEditingController(
      text: _showCustom ? widget.value : '',
    );
  }

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  void _selectSuit(TrumpSuit suit, bool selected) {
    HapticFeedback.selectionClick();
    setState(() => _showCustom = false);
    widget.onChanged(selected ? suit.label : '');
  }

  void _toggleCustom(bool selected) {
    setState(() => _showCustom = selected);
    widget.onChanged(selected ? _customController.text : '');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final selectedSuit = _showCustom ? null : TrumpSuit.fromNote(widget.value);
    final round = widget.roundIndex;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Trump',
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final suit in TrumpSuit.values) ...[
                ChoiceChip(
                  key: ValueKey('trump-$round-${suit.name}'),
                  showCheckmark: false,
                  avatar: Text(
                    suit.symbol,
                    style: TextStyle(
                      fontSize: 16,
                      color: suit.isRed
                          ? colors.redSuit
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                  label: Text(suit.label),
                  selected: selectedSuit == suit,
                  onSelected: widget.enabled
                      ? (selected) => _selectSuit(suit, selected)
                      : null,
                ),
                const SizedBox(width: 8),
              ],
              ChoiceChip(
                key: ValueKey('trump-$round-other'),
                showCheckmark: false,
                avatar: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Other'),
                selected: _showCustom,
                onSelected: widget.enabled ? _toggleCustom : null,
              ),
            ],
          ),
        ),
        if (_showCustom) ...[
          const SizedBox(height: 8),
          TextField(
            key: ValueKey('trump-note-$round'),
            controller: _customController,
            enabled: widget.enabled,
            textCapitalization: TextCapitalization.sentences,
            inputFormatters: [LengthLimitingTextInputFormatter(40)],
            decoration: const InputDecoration(
              labelText: 'Trump note',
              hintText: 'e.g. Wizard turned up – dealer chose red',
              isDense: true,
            ),
            onChanged: widget.onChanged,
          ),
        ],
      ],
    );
  }
}
