import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// A numeric text field flanked by large minus and plus buttons.
///
/// Tapping the buttons is the fastest way to enter a bid or trick count at the
/// table; the field still accepts typing for larger numbers.
class NumberStepperField extends StatefulWidget {
  final Key? fieldKey;
  final TextEditingController controller;
  final String label;

  /// Used in button tooltips, e.g. "Increase Alice's bid".
  final String semanticSubject;
  final int max;
  final bool enabled;
  final ValueChanged<String> onChanged;
  final FormFieldValidator<String>? validator;

  const NumberStepperField({
    super.key,
    this.fieldKey,
    required this.controller,
    required this.label,
    required this.semanticSubject,
    required this.max,
    required this.enabled,
    required this.onChanged,
    this.validator,
  });

  @override
  State<NumberStepperField> createState() => _NumberStepperFieldState();
}

class _NumberStepperFieldState extends State<NumberStepperField> {
  /// Set once the surrounding form has validated this field. Until then the
  /// message stays hidden, matching [TextFormField]'s own error timing.
  bool _validated = false;
  String? _error;

  int? get _value => int.tryParse(widget.controller.text.trim());

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(NumberStepperField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    if (!_validated) {
      return;
    }
    final error = widget.validator?.call(widget.controller.text);
    if (_error == error) {
      return;
    }
    setState(() => _error = error);
  }

  /// The input sits between the step buttons, so the field's own error line
  /// is narrower than "Required". Copy the message out under the whole control.
  /// Called from [InputDecoration.errorBuilder] during build, so the update
  /// waits until the frame finishes.
  void _showFieldError(String error) {
    _validated = true;
    if (_error == error) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _error == error) {
        return;
      }
      setState(() => _error = error);
    });
  }

  void _step(int delta) {
    final current = _value;
    final next = current == null
        ? (delta > 0 ? 1 : 0)
        : (current + delta).clamp(0, widget.max);
    final text = '$next';
    if (text == widget.controller.text) {
      return;
    }
    HapticFeedback.selectionClick();
    widget.controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    widget.onChanged(text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final current = _value;
    final canDecrease = widget.enabled && (current == null || current > 0);
    final canIncrease =
        widget.enabled && (current == null || current < widget.max);
    final error = _error;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Buttons stay out of focus traversal so the keyboard's "next"
            // action moves straight from field to field.
            ExcludeFocus(
              child: IconButton.filledTonal(
                tooltip:
                    'Decrease ${widget.semanticSubject} ${widget.label.toLowerCase()}'
                        .trim(),
                onPressed: canDecrease ? () => _step(-1) : null,
                icon: const Icon(Icons.remove),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: TextFormField(
                key: widget.fieldKey,
                controller: widget.controller,
                enabled: widget.enabled,
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(2),
                ],
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                decoration: InputDecoration(
                  labelText: widget.label,
                  floatingLabelAlignment: FloatingLabelAlignment.center,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 8,
                  ),
                ),
                // Keep the red border and label, but do not draw the message
                // in the narrow field. [_error] is that same message.
                errorBuilder: (context, errorText) {
                  _showFieldError(errorText);
                  return const SizedBox.shrink();
                },
                validator: widget.validator,
                onChanged: widget.onChanged,
              ),
            ),
            const SizedBox(width: 4),
            ExcludeFocus(
              child: IconButton.filledTonal(
                tooltip:
                    'Increase ${widget.semanticSubject} ${widget.label.toLowerCase()}'
                        .trim(),
                onPressed: canIncrease ? () => _step(1) : null,
                icon: const Icon(Icons.add),
              ),
            ),
          ],
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              error,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelMedium?.copyWith(
                color: scheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}
