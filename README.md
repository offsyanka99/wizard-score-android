[![Buy Me a Coffee](https://img.shields.io/badge/Buy%20Me%20a%20Coffee-hummersoft-FFDD00?logo=buymeacoffee&logoColor=black)](https://buymeacoffee.com/hummersoft)

# Wizard Scorekeeper

A modern, offline score pad for the **Wizard** card game, built with Flutter for Android and iOS.

Current release: **1.2.1** (version code 6). See [CHANGELOG.md](CHANGELOG.md).

> **Scorekeeping only.** The app does not play the card game — it replaces the paper score sheet,
> does the arithmetic, and keeps your game history.

## Features

**Scoring at the table**

- 3–6 players with the official game lengths (20 / 15 / 12 / 10 rounds).
- Large **− / +** steppers for bids and tricks, so most rounds need no keyboard at all. Typing still
  works; inputs accept digits only.
- Live round score (**+30**, **−10**) and running total on every player card.
- Pinned round header: progress bar, dealer, cards dealt, **total bids vs. cards** ("over by 1",
  "under by 2", "even") and **tricks entered vs. cards**.
- Dealer and first-bidder badges; the dealer rotates automatically.
- Pinned **Previous / Next round** bar with inline validation (every value present, within the card
  limit, and tricks adding up to the cards dealt).
- One-tap **trump** quick picks (♥ ♦ ♣ ♠, no trump) plus a free-text note for custom decks.
- Optional official variant **"Bids can't match tricks"**: warns when the total of bids equals the
  cards dealt and tells the dealer which bid is not allowed.
- **Score sheet** view (the classic paper grid) with bid/tricks, round score and running totals;
  tap a round to jump back and correct it.
- Keeps the screen awake while scoring (configurable).

**Results and history**

- Final results with winner / joint winners, shared places for ties and bid accuracy per player.
- **Share** results as text, **Play again** with the same players, or **Edit scores** to reopen a
  finished game and fix a mistake.
- Auto-save after every change; resume the current game or any unfinished past game.
- Past games list with delete confirmation.
- **Statistics** across finished games: wins, win rate, average and best score, and bid accuracy.

**App**

- Material 3 design with a custom indigo theme, light/dark/system mode, edge-to-edge layout and
  Android predictive back.
- Works completely offline; no permissions, accounts or analytics.
- Recovery path for unreadable saved data (kept as a backup, never silently deleted).

## Scoring rules

| Result     | Points                                   |
|------------|------------------------------------------|
| Exact bid  | 20 + 10 × tricks taken                   |
| Missed bid | −10 × \|bid − tricks taken\|             |

Round *n* deals *n* cards to each player. The player to the dealer's left bids first; the dealer bids
last. The rules are also available in the app under **Settings → Scoring rules**.

## Tech stack

| Concern          | Choice                                                                 |
|------------------|------------------------------------------------------------------------|
| Framework        | Flutter 3.50 (stable), Dart 3.14                                        |
| UI               | `material_ui` (Material 3, decoupled from the Flutter SDK)              |
| State            | Riverpod 3 for app settings; local widget state for screens             |
| Persistence      | `shared_preferences` with versioned JSON (`wizard_scorekeeper.library.v1`) |
| Platform plugins | `share_plus` (share sheet), `wakelock_plus` (keep screen on), `package_info_plus` (About version) |
| Platforms        | Android 8.0+ (API 26), iOS 13+                                          |

## Project structure

```
.github/CODEOWNERS        Default code owner for the whole repository (@offsyanka99)
lib/
  main.dart                 App bootstrap, ProviderScope, theme mode
  models/                   Immutable domain models (Game, GameSession, RoundDraft, TrumpSuit, …)
  services/                 Pure Dart logic: scoring, game setup/updates, drafts, standings,
                            statistics, JSON codec, storage, result sharing
  providers/                Riverpod providers (settings, wake lock)
  screens/                  Home, New game, Scoring, Score sheet, Results, Statistics, Settings
  widgets/                  Reusable UI (steppers, avatars, banners, standings, trump picker, …)
  theme/                    AppTheme and AppColors (semantic colors as a ThemeExtension)
test/                       Unit and widget tests (see "Testing")
docs/                       Requirements, architecture, review notes, user guide
assets/images/              App icon used inside the app
```

See [docs/architecture.md](docs/architecture.md) for the data flow and design decisions.

## Getting started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) 3.50+ with `flutter` on your `PATH`.
- Android: Android Studio / Android SDK (API 26+). iOS: Xcode with iOS 13+ support.

### Run

```bash
flutter pub get
flutter run
```

### Verify

```bash
flutter analyze
flutter test
```

### Build

```bash
flutter build apk --release        # also writes "Wizard Scorekeeper - <version>.apk"
flutter build appbundle --release  # for Google Play
```

The release build type is currently signed with the debug key (see
[android/app/build.gradle.kts](android/app/build.gradle.kts)); configure a real signing key before
publishing.

## Testing

The suite covers the pure scoring/game logic, JSON persistence, settings persistence and the main
user flows as widget tests. Shared helpers live in [test/test_helpers.dart](test/test_helpers.dart):

- `pumpScreen` / `pumpApp` wrap widgets in the app theme and a `ProviderScope`.
- `FakeWakeLock` replaces the platform wake lock so tests can assert it is requested and released.

## Data and privacy

All data stays on the device in shared preferences. Nothing is sent over the network. Android's
automatic backup includes the saved games. If saved data ever becomes unreadable, **Reset saved
data** on the home screen moves it to `wizard_scorekeeper.library.v1.backup` before starting over.

## Documentation

- [CHANGELOG.md](CHANGELOG.md) — release notes.
- [docs/user-guide.md](docs/user-guide.md) — how to use the app at the table.
- [docs/architecture.md](docs/architecture.md) — layers, data flow, persistence format.
- [docs/review-2026-12.md](docs/review-2026-12.md) — December 2026 review: bugs found and fixed,
  UI modernization, dependency changes and recommendations.
- [docs/requirements.md](docs/requirements.md) — original functional and technical requirements.

## Code owners

[@offsyanka99](https://github.com/offsyanka99) owns the whole repository. The rule is in
[.github/CODEOWNERS](.github/CODEOWNERS) (`* @offsyanka99`), so GitHub requests that review on
every pull request.

## License

Private project — all rights reserved.
