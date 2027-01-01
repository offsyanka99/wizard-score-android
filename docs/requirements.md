# Wizard Scorekeeper — Requirements

## 1. Overview

A simple, offline mobile application for **tracking scores** in the card game Wizard. 

> **This is a scorekeeping tool only.** It does not play the card game. Its purpose is to replace the paper score sheet and automatically calculate points according to official rules.

The app will be built with **Flutter** to support both Android and iOS from the start.

## 2. Functional Requirements

### 2.1 Game Setup
- Allow creation of a new game with 3 to 6 players.
- Enter player names.
- Optional: set starting dealer.
- Support standard game lengths:
  - 3 players → 20 rounds
  - 4 players → 15 rounds
  - 5 players → 12 rounds
  - 6 players → 10 rounds
- Allow custom number of rounds (optional, later phase).

### 2.2 Scoring
- For each round and each player, record:
  - Bid (number of tricks predicted)
  - Actual tricks taken
- Automatically calculate round score:
  - If bid == actual: `20 + (actual × 10)`
  - Else: `-10 × |bid − actual|`
- Maintain running total for each player.
- Display current standings clearly.
- Optional: mark dealer for each round.
- Optional: note trump suit when a Wizard is turned up (future enhancement).

### 2.3 Game Flow
- Progress through rounds sequentially.
- Ability to go back and edit previous rounds.
- Show final scores and winner(s) at the end of the game.
- Save/load games (local storage).

### 2.4 UI/UX
- Clean, modern, and readable interface suitable for use during a game (large touch targets).
- Built with Flutter for a consistent, pleasant look on both Android and iOS.
- Dark/light theme support.
- Minimal number of taps to enter bid + actual.
- Portrait orientation preferred (landscape optional).

## 3. Technical Requirements

### 3.1 Platform
- **Flutter** (latest stable channel)
- Targets: Android + iOS
- Minimum Android: API 26 (Android 8.0) or higher
- Minimum iOS: 13.0 or higher
- Offline only (no network required)

### 3.2 Libraries & Tools (latest stable as of Dec 2026)
- **Flutter SDK**: latest stable
- **Dart**: latest stable bundled with Flutter
- Recommended state management: **Riverpod** (or Provider)
- Local storage: **Hive**, **Isar**, or **shared_preferences** + simple JSON (to be decided)
- Optional: **flutter_riverpod**, **go_router** for navigation

### 3.3 Architecture
- Recommended: Feature-first or layered architecture
- Clear separation of scoring logic (pure Dart functions)
- State management via Riverpod/Provider
- Simple navigation between setup → scoring → results screens

### 3.4 Non-functional
- Fast and responsive (no lag during data entry)
- Works offline completely
- Simple and maintainable codebase
- No unnecessary permissions
- Pleasant, modern visual design

## 4. Out of Scope (for initial version)
- Playing the card game itself (no cards, no trick resolution)
- Online multiplayer / cloud sync
- Statistics across multiple games
- Advanced variants (hidden bids, tournament rules, etc.)

## 5. Future Enhancements
- Game history and statistics
- Export/share results
- Optional "even bids" rule enforcement
- Custom themes
- Quick score entry widgets

## 6. Implementation Status (v1.2.0)

| Requirement | Status |
|-------------|--------|
| 3–6 players, names, optional starting dealer | Done (plus random dealer and duplicate-name check) |
| Standard game lengths | Done |
| Custom number of rounds | Not implemented |
| Bid/actual entry, automatic scoring, running totals | Done (steppers + typing) |
| Standings, dealer marker, trump note | Done (trump quick picks + free text) |
| Sequential rounds, edit previous rounds | Done (Previous and score-sheet jump) |
| Final scores and winner(s) | Done (ties share places) |
| Save/load games | Done (auto-save, resume, history, corrupt-data recovery) |
| Dark/light theme | Done (system/light/dark setting) |
| Game history and statistics | Done |
| Export/share results | Done (text share) |
| Optional "even bids" rule | Done as a non-blocking warning: total bids may not equal the cards dealt |
| Custom themes | Theme mode only |
| Quick score entry widgets | Done (− / + steppers) |

See [review-2026-12.md](review-2026-12.md) for details.

---

*Document version: 2.1 — 1 January 2027. App release 1.2.1 (version code 6).*
