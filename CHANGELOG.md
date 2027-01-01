# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/).

## [1.2.1] — 2027-01-01

### Fixed

- "Required" under a bid or tricks field stays on one line. The message sits under the whole stepper instead of the narrow input.
- "Previous" on the scoring action bar stays on one line on a phone.

### Changed

- [@offsyanka99](https://github.com/offsyanka99) is the code owner for the whole repository
  (`.github/CODEOWNERS`).

## [1.2.0] — 2027-01-01

A full UI modernization, new features around the score pad, and a round of bug fixes.
Saved games from 1.1.x load unchanged (same JSON format, version 1).

### Added

- **Bid and tricks steppers**: large − / + buttons around each input for entry without the keyboard,
  with haptic feedback.
- **Round header** pinned under the app bar: progress bar, dealer, cards dealt, total bids vs. cards
  ("over by 1" / "under by 2" / "even") and tricks entered vs. cards.
- **Pinned action bar** with Previous / Next round (or Finish game) and inline status banners.
- **Dealer** and **Bids first** badges on player cards; colored player avatars used across screens.
- **Trump quick picks** (Hearts, Diamonds, Clubs, Spades, No trump) plus "Other" for a free-text note.
- **Score sheet** screen: the paper-style grid of all rounds with bid/tricks, round score and running
  totals; tap a round to jump to it.
- **"Dealer can't bid N"** hint when the "bids can't match tricks" rule is active.
- **Results**: winner hero card, shared places for ties, bids made per player, score sheet access,
  **Play again** (setup prefilled with the same players) and **Edit scores** (reopen a finished game).
- **Statistics** screen: games finished, highest score and, per player, wins, win rate, average,
  best score and bid accuracy.
- **Settings** screen (Riverpod, persisted): light / dark / system theme, keep screen on while
  scoring, scoring rules reference, About.
- **New game** setup: segmented player-count picker, starting-dealer chips with a **Random** option,
  **Same players as last game** shortcut, seating-order hint, and duplicate-name validation.
- **Reset saved data** on the home screen when stored data cannot be read; the raw data is kept under
  `wizard_scorekeeper.library.v1.backup`.
- Android predictive back gesture support and an edge-to-edge layout.
- Tests for drafts, statistics, settings, storage reset and the new flows (114 tests in total).

### Changed

- New Material 3 theme with an indigo brand seed, semantic `AppColors` (success, warning, gold,
  red suits, player colors), filled cards and sentence-case buttons.
- Home screen redesigned: hero header, current game card with avatars, progress and leader, and
  card-style past games with icons.
- Share text now lists ranked standings (ties share a place), the winner line and rounds played.
- About dialog reads the version from the installed package instead of a hard-coded string.
- Starting a game or finishing it **replaces** the previous screen, so Back returns to Home.
- Confirmation dialogs use the standard Material `AlertDialog` (destructive actions in red).
- Dependencies: `material_ui` ^1.14.0; added `wakelock_plus` and `package_info_plus`; removed the
  unused `cupertino_icons`. In-app icon moved to `assets/images/app_icon.png`.
- Android launcher label is now "Wizard Scorekeeper" instead of `wizard_scorekeeper`.

### Fixed

- The "no even total bids" toggle on the scoring screen was inverted: it was disabled during play and
  only enabled (but ignored) after the game ended.
- The optional rule checked whether total bids were an **even number**; the official Wizard variant
  forbids total bids **equal to the number of cards dealt**.
- Back from the scoring screen returned to the filled-in setup form; pressing Start again created a
  duplicate game and archived the first one.
- Failing to delete or resume a past game replaced the whole home screen with a load error and
  disabled New game until a reload.
- Unreadable saved data left the app permanently unable to start a game.
- Leaving an edited, previously completed round with Previous kept the old committed result, so stored
  totals (home screen, history, statistics) disagreed with the score sheet.
- Bid and tricks fields accepted signs, decimals and letters (the validator caught them only on Next).
- Duplicate player names were accepted, making standings and statistics ambiguous.
- Tied players were shown with different places (1., 2.) in standings.
- Player-card badges could overflow on narrow phones or with large accessibility text.

## [1.1.2]

- Improved scoring layout: compact bid/actual inputs, round score and running total on one row,
  fixed round header.

## [1.1.1]

- First complete release: game setup, round entry with validation, dealer rotation, standings,
  final results, local persistence with auto-save, past games, sharing, optional rules and trump
  notes.
