import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// A numeric text field flanked by large minus and plus buttons.
///
/// Tapping the buttons is the fastest way to enter a bid or trick count at the
/// table; the field still accepts typing for larger numbers.
class NumberStepperField extends StatelessWidget {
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

  int? get _value => int.tryParse(controller.text.trim());

  void _step(int delta) {
    final current = _value;
    final next = current == null
        ? (delta > 0 ? 1 : 0)
        : (current + delta).clamp(0, max);
    final text = '$next';
    if (text == controller.text) {
      return;
    }
    HapticFeedback.selectionClick();
    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    onChanged(text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final current = _value;
        final canDecrease = enabled && (current == null || current > 0);
        final canIncrease = enabled && (current == null || current < max);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Buttons stay out of focus traversal so the keyboard's "next"
            // action moves straight from field to field.
            ExcludeFocus(
              child: IconButton.filledTonal(
                tooltip: 'Decrease $semanticSubject ${label.toLowerCase()}'
                    .trim(),
                onPressed: canDecrease ? () => _step(-1) : null,
                icon: const Icon(Icons.remove),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: TextFormField(
                key: fieldKey,
                controller: controller,
                enabled: enabled,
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
                  labelText: label,
                  floatingLabelAlignment: FloatingLabelAlignment.center,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 8,
                  ),
                  errorMaxLines: 2,
                ),
                validator: validator,
                onChanged: onChanged,
              ),
            ),
            const SizedBox(width: 4),
            ExcludeFocus(
              child: IconButton.filledTonal(
                tooltip: 'Increase $semanticSubject ${label.toLowerCase()}'
                    .trim(),
                onPressed: canIncrease ? () => _step(1) : null,
                icon: const Icon(Icons.add),
              ),
            ),
          ],
        );
      },
    );
  }
}
