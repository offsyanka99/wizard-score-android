import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

enum BannerTone { info, success, warning, error }

/// A compact, colored message strip for inline status and validation feedback.
class InfoBanner extends StatelessWidget {
  final String message;
  final BannerTone tone;
  final IconData? icon;
  final Widget? action;
  final Key? textKey;

  const InfoBanner({
    super.key,
    required this.message,
    this.tone = BannerTone.info,
    this.icon,
    this.action,
    this.textKey,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppColors.of(context);
    final (background, foreground, defaultIcon) = switch (tone) {
      BannerTone.info => (
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
        Icons.info_outline,
      ),
      BannerTone.success => (
        colors.successContainer,
        colors.onSuccessContainer,
        Icons.check_circle_outline,
      ),
      BannerTone.warning => (
        colors.warningContainer,
        colors.onWarningContainer,
        Icons.warning_amber_rounded,
      ),
      BannerTone.error => (
        scheme.errorContainer,
        scheme.onErrorContainer,
        Icons.error_outline,
      ),
    };
    return Semantics(
      liveRegion: true,
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          borderRadius: const BorderRadius.all(Radius.circular(14)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Row(
            children: [
              Icon(icon ?? defaultIcon, color: foreground, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  key: textKey,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: foreground),
                ),
              ),
              if (action != null) ...[const SizedBox(width: 8), action!],
            ],
          ),
        ),
      ),
    );
  }
}
