import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// A colored circle with a player's initials; the color follows seat order.
class PlayerAvatar extends StatelessWidget {
  final String name;
  final int colorIndex;
  final double radius;

  const PlayerAvatar({
    super.key,
    required this.name,
    required this.colorIndex,
    this.radius = 18,
  });

  static String initialsOf(String name) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.isEmpty) {
      return '?';
    }
    String first(String word) => String.fromCharCodes(word.runes.take(1));
    if (words.length == 1) {
      return first(words.first).toUpperCase();
    }
    return (first(words.first) + first(words.last)).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = AppColors.of(context)
        .playerColor(colorIndex);
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: radius,
        backgroundColor: background,
        foregroundColor: foreground,
        child: Text(
          initialsOf(name),
          style: TextStyle(
            fontSize: radius * 0.8,
            fontWeight: FontWeight.w700,
            color: foreground,
          ),
        ),
      ),
    );
  }
}

/// A row of overlapping avatars, used for compact game summaries.
class PlayerAvatarStack extends StatelessWidget {
  final List<String> names;
  final double radius;

  const PlayerAvatarStack({super.key, required this.names, this.radius = 14});

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;
    final step = radius * 1.4;
    return SizedBox(
      height: radius * 2 + 4,
      width: names.isEmpty ? 0 : step * (names.length - 1) + radius * 2 + 4,
      child: Stack(
        children: [
          for (var index = 0; index < names.length; index++)
            Positioned(
              left: step * index,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: surface, width: 2),
                ),
                child: PlayerAvatar(
                  name: names[index],
                  colorIndex: index,
                  radius: radius,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
