# Architecture

This document explains how Wizard Scorekeeper is organized, how data flows through it, and why the
main design decisions were made.

## Layers

```mermaid
flowchart TD
    UI["screens/ + widgets/<br/>Flutter UI, local widget state"]
    P["providers/<br/>Riverpod: settings, wake lock"]
    S["services/<br/>pure Dart logic"]
    M["models/<br/>immutable domain objects"]
    ST["GameStorage<br/>shared_preferences + JSON"]
    UI --> P
    UI --> S
    UI --> ST
    S --> M
    ST --> S
    P --> SP[(SharedPreferences)]
    ST --> SP
```

| Layer       | Responsibility | Depends on Flutter? |
|-------------|----------------|---------------------|
| `models/`   | Immutable data: `Player`, `RoundEntry`, `Game`, `RoundDraft`, `GameSession`, `GameLibrary`, `PlayerScore`, `TrumpSuit` | No |
| `services/` | Scoring (`scoring_engine`), setup (`game_setup`), round commits and dealer rotation (`game_updates`), draft evaluation (`round_drafts`), standings and ranks (`standings`), statistics (`statistics`), JSON codec (`game_json`), persistence (`game_storage`), sharing (`result_share`) | Only `game_storage` (shared_preferences) and `result_share` (share_plus) |
| `providers/`| App-wide settings (`settingsProvider`) and the wake lock wrapper (`screenWakeLockProvider`) | Riverpod |
| `widgets/`  | Reusable, stateless-first UI building blocks | Yes |
| `screens/`  | One file per route | Yes |
| `theme/`    | `AppTheme` (Material 3 theme) and `AppColors` (`ThemeExtension` with semantic colors) | Yes |

All scoring rules live in pure functions with unit tests. Screens never compute points themselves.

## Game state: drafts vs. committed rounds

A `GameSession` holds two views of every round:

- **Drafts** (`List<List<RoundDraft>>`): the raw text the user typed for each player's bid and
  tricks. Drafts can be incomplete or invalid, which lets partially entered rounds be auto-saved and
  restored exactly.
- **Committed rounds** (`Game.rounds`, `Game.totals`): validated `RoundEntry` lists. A round is only
  committed when every player has a bid and tricks within the card limit and the tricks add up to the
  cards dealt (`completedEntries` in `services/round_drafts.dart`).

The scoring screen shows live scores from drafts (`totalsFromDrafts`) so numbers update while
typing. Committed data powers the home screen, history, statistics, sharing and results.

To keep both views consistent, every navigation away from a round re-synchronizes it:

| Action | Effect on the round being left |
|--------|--------------------------------|
| **Next round** | Validated; blocked with feedback if invalid; committed if valid. |
| **Previous round** / jump back from the score sheet | Committed if valid; an earlier commit is cleared if the round was edited into an invalid state (`clearRound`). |
| Jump forward from the score sheet | Only allowed up to the first round that still needs input; every round in between is committed. |
| **Finish game** (last round) | Validated, committed, then `GameStorage.completeGame` archives the session atomically. |

The dealer is derived from the starting dealer and the round index (`moveToRound`,
`dealerForRound`), so moving backwards and forwards is symmetric.

## Persistence

`GameStorage` stores one JSON document under `wizard_scorekeeper.library.v1`:

```json
{
  "version": 1,
  "currentGame": { "id": "...", "updatedAt": "...", "noEvenTotalBids": false,
                   "trumpSuits": ["Hearts", ""], "game": { ... }, "drafts": [[...]] },
  "pastGames": [ ... ]
}
```

- **Serialized writes**: every mutation is queued (`_enqueue`) so rapid auto-saves cannot finish out
  of order and overwrite newer data.
- **Strict decoding**: `decodeGameLibrary` validates types and shapes and throws `FormatException`
  on anything unexpected. `GameStorage` converts all failures into a `GameStorageException` with a
  safe message that never contains stored data.
- **Backward compatibility**: fields added after the first release (`noEvenTotalBids`, `trumpSuits`)
  are optional on read. Trump notes are free text; the quick picks store their label (e.g.
  `"Hearts"`), so older notes remain readable.
- **Recovery**: `resetLibrary()` copies unreadable data to `wizard_scorekeeper.library.v1.backup`
  before clearing the main key, so a reset never destroys data.

Settings are stored separately under `wizard_scorekeeper.settings.*` keys by `SettingsController`.

## State management

- **App settings** use Riverpod (`NotifierProvider<SettingsController, AppSettings>`). `main()`
  overrides `sharedPreferencesProvider` with the real instance; without an override (e.g. in tests)
  settings fall back to defaults and are simply not persisted.
- **Screens** keep their working state locally (`StatefulWidget`) and receive the `GameStorage` via
  constructor injection. This keeps each screen testable with an in-memory `SharedPreferences` mock.
- **Keep screen on**: `KeepScreenOn` wraps the scoring screen, listens to the setting with
  `ref.listenManual`, and releases the wake lock on dispose. The platform call is isolated behind
  `screenWakeLockProvider` so tests can inject `FakeWakeLock`.

## Navigation

```mermaid
flowchart LR
    Home -->|New game| NewGame
    NewGame -->|Start game: replace| Scoring
    Home -->|Resume / unfinished past game| Scoring
    Scoring -->|Score sheet| ScoreSheet
    ScoreSheet -->|tap round: pop with index| Scoring
    Scoring -->|Finish game: replace| Results
    Home -->|finished past game| Results
    Results -->|Edit scores: replace| Scoring
    Results -->|Play again: push, clear to Home| NewGame
    Home --> Settings
    Home --> Statistics
```

Replacing routes at the setup → scoring → results transitions guarantees that Back always returns
to Home and never to a stale form that could create a duplicate game. `HomeScreen` subscribes to a
`RouteObserver` and reloads the library whenever it becomes visible again.

## UI system

- **Theme**: `ColorScheme.fromSeed` with the brand indigo `#4B3FB5`; filled cards without elevation,
  rounded inputs, 52 dp button height, floating snack bars, transparent system bars.
- **Semantic colors**: `AppColors` provides success/warning containers, a gold accent for winners,
  suit red, and six player color pairs. All are generated with the same tonal algorithm so they
  harmonize in light and dark mode.
- **Accessibility**: 48 dp touch targets, tooltips on icon buttons (e.g. "Increase Alice's bid"),
  live-region banners for validation feedback, tabular figures for scores, and layouts that scale
  down instead of overflowing at large text sizes (covered by a widget test at 1.6× text scale).
- **Responsive**: content is constrained to 600–720 dp and centered on tablets and in landscape.

## Testing

| Area | Files |
|------|-------|
| Scoring, setup, updates, standings, models | `scoring_engine_test`, `game_setup_test`, `game_updates_test`, `standings_test`, `domain_models_test` |
| Drafts and statistics | `round_drafts_test`, `statistics_test` |
| Persistence | `persistence_test`, `persistence_ui_test` |
| Screens and flows | `scoring_screen_test`, `new_game_screen_test`, `phase5_test`, `ui_regressions_test`, `settings_test`, `widget_test` |

Run everything with `flutter analyze && flutter test`.

## Repository

[@offsyanka99](https://github.com/offsyanka99) is the code owner for every path. The rule lives in
`.github/CODEOWNERS`:

```
* @offsyanka99
```
