import 'package:material_ui/material_ui.dart';

/// Shows a score with a short enter animation when its value changes.
class AnimatedScoreText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final Key? textKey;

  const AnimatedScoreText(this.text, {super.key, this.style, this.textKey});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      reverseDuration: Duration.zero,
      layoutBuilder: (Widget? currentChild, List<Widget> previousChildren) {
        return currentChild ?? const SizedBox.shrink();
      },
      transitionBuilder: (Widget child, Animation<double> animation) {
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1).animate(animation),
            child: child,
          ),
        );
      },
      child: KeyedSubtree(
        key: ValueKey<String>(text),
        child: Text(text, key: textKey, style: style),
      ),
    );
  }
}
