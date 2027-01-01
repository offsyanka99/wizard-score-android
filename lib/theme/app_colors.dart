import 'package:material_ui/material_ui.dart';

/// Semantic colors that Material's [ColorScheme] does not provide.
///
/// Every color is derived from a seed with the same tonal algorithm as the
/// main scheme, so the palette stays harmonious in light and dark mode.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  final Color success;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color warningContainer;
  final Color onWarningContainer;
  final Color gold;
  final Color redSuit;

  /// Background and foreground pairs used to tell players apart.
  final List<(Color, Color)> playerColors;

  const AppColors({
    required this.success,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.gold,
    required this.redSuit,
    required this.playerColors,
  });

  static const List<Color> _playerSeeds = <Color>[
    Color(0xFF3F51B5),
    Color(0xFF00897B),
    Color(0xFFD81B60),
    Color(0xFFF57C00),
    Color(0xFF7B1FA2),
    Color(0xFF0288D1),
  ];

  factory AppColors.fromBrightness(Brightness brightness) {
    ColorScheme scheme(Color seed) =>
        ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
    final success = scheme(const Color(0xFF2E7D32));
    final warning = scheme(const Color(0xFFF9A825));
    final isDark = brightness == Brightness.dark;
    return AppColors(
      success: success.primary,
      successContainer: success.primaryContainer,
      onSuccessContainer: success.onPrimaryContainer,
      warningContainer: warning.primaryContainer,
      onWarningContainer: warning.onPrimaryContainer,
      gold: isDark ? const Color(0xFFFFD54F) : const Color(0xFFC79100),
      redSuit: isDark ? const Color(0xFFFF8A80) : const Color(0xFFC62828),
      playerColors: _playerSeeds
          .map((seed) {
            final playerScheme = scheme(seed);
            return (
              playerScheme.primaryContainer,
              playerScheme.onPrimaryContainer,
            );
          })
          .toList(growable: false),
    );
  }

  /// Returns the extension, falling back to light colors for bare themes.
  static AppColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppColors>() ??
        AppColors.fromBrightness(theme.brightness);
  }

  (Color, Color) playerColor(int index) {
    return playerColors[index % playerColors.length];
  }

  @override
  AppColors copyWith({
    Color? success,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? gold,
    Color? redSuit,
    List<(Color, Color)>? playerColors,
  }) {
    return AppColors(
      success: success ?? this.success,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      gold: gold ?? this.gold,
      redSuit: redSuit ?? this.redSuit,
      playerColors: playerColors ?? this.playerColors,
    );
  }

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) {
      return this;
    }
    return AppColors(
      success: Color.lerp(success, other.success, t)!,
      successContainer: Color.lerp(
        successContainer,
        other.successContainer,
        t,
      )!,
      onSuccessContainer: Color.lerp(
        onSuccessContainer,
        other.onSuccessContainer,
        t,
      )!,
      warningContainer: Color.lerp(
        warningContainer,
        other.warningContainer,
        t,
      )!,
      onWarningContainer: Color.lerp(
        onWarningContainer,
        other.onWarningContainer,
        t,
      )!,
      gold: Color.lerp(gold, other.gold, t)!,
      redSuit: Color.lerp(redSuit, other.redSuit, t)!,
      playerColors: List.generate(playerColors.length, (index) {
        final (background, foreground) = playerColors[index];
        final (otherBackground, otherForeground) = other.playerColor(index);
        return (
          Color.lerp(background, otherBackground, t)!,
          Color.lerp(foreground, otherForeground, t)!,
        );
      }, growable: false),
    );
  }
}
