import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

const String appName = 'Wizard Scorekeeper';
const String appIconAsset = 'assets/images/app_icon.png';
const String contactEmail = 'hummersoft@mailbox.org';

/// Shows the About dialog with the version read from the installed package.
Future<void> showAppAboutDialog(BuildContext context) async {
  var version = '';
  try {
    final info = await PackageInfo.fromPlatform();
    version = info.version;
  } on Object {
    // The version is informational only; show the dialog without it.
  }
  if (!context.mounted) {
    return;
  }
  showAboutDialog(
    context: context,
    applicationName: appName,
    applicationVersion: version.isEmpty ? null : version,
    applicationIcon: ClipRRect(
      borderRadius: const BorderRadius.all(Radius.circular(12)),
      child: Image.asset(
        appIconAsset,
        key: const ValueKey('about-app-icon'),
        width: 48,
        height: 48,
      ),
    ),
    applicationLegalese: 'An offline score pad for the Wizard card game.',
    children: const [
      Padding(
        padding: EdgeInsets.only(top: 16),
        child: Text('Contact: $contactEmail', key: ValueKey('about-contact')),
      ),
    ],
  );
}

/// Shows a short reference of the official scoring rules.
Future<void> showScoringRulesSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) {
      final textTheme = Theme.of(sheetContext).textTheme;
      Widget rule(IconData icon, String title, String body) {
        return ListTile(
          leading: Icon(icon),
          title: Text(title),
          subtitle: Text(body),
        );
      }

      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text('Scoring rules', style: textTheme.titleLarge),
              ),
              rule(
                Icons.check_circle_outline,
                'Exact bid',
                '20 points plus 10 points for every trick taken.',
              ),
              rule(
                Icons.remove_circle_outline,
                'Missed bid',
                'Minus 10 points for every trick over or under the bid.',
              ),
              rule(
                Icons.style_outlined,
                'Rounds',
                'Round 1 deals one card each, round 2 two cards, and so on '
                    'until the 60-card deck runs out: 20 rounds for 3 players, '
                    '15 for 4, 12 for 5 and 10 for 6.',
              ),
              rule(
                Icons.rotate_right,
                'Dealer',
                'The deal passes clockwise. The player to the dealer\'s left '
                    'bids first and the dealer bids last.',
              ),
              rule(
                Icons.rule,
                "Optional: bids can't match tricks",
                'For experienced players. The total of all bids may not equal '
                    'the number of cards dealt, so at least one player must '
                    'miss. The dealer has to pick a different bid.',
              ),
            ],
          ),
        ),
      );
    },
  );
}
