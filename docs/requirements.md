# Wizard Score App — Requirements

## 1. Overview

A simple, offline Android application for tracking scores in the card game **Wizard**. The app should replace paper score sheets and automatically calculate points according to official rules.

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
- Clean, readable interface suitable for use during a game (large touch targets).
- Portrait and landscape support (or primarily portrait).
- Dark/light theme support.
- Minimal number of taps to enter bid + actual.

## 3. Technical Requirements

### 3.1 Platform
- Android (Kotlin)
- Minimum SDK: 26 (Android 8.0)
- Target SDK: latest stable (API 36 or higher as of late 2026)
- Offline only (no network required)

### 3.2 Libraries & Tools (latest stable as of Dec 2026)
- **Jetpack Compose BOM**: `2026.12.00` (or newer stable)
- **Compose UI / Foundation / Material3**: managed via BOM (stable 1.13.x line)
- **Android Gradle Plugin**: 9.5.x (stable)
- **Gradle**: 9.6+
- **Kotlin**: 2.2.x or higher (compatible with AGP 9.5)
- **Activity Compose**: latest stable (e.g. 1.13.x)
- **Lifecycle ViewModel Compose**: latest stable
- **Navigation Compose**: latest stable (if multi-screen)
- **Room** or **DataStore Preferences**: for local persistence (latest stable)
- Android Studio: latest stable (Rabbit series or newer)

### 3.3 Architecture
- Recommended: MVVM with ViewModel + StateFlow / Compose state
- Single Activity + Compose navigation (or simple screens)
- Clear separation of game logic (pure Kotlin scoring engine)

### 3.4 Non-functional
- Fast and responsive (no lag during data entry)
- Works offline completely
- Simple and maintainable codebase
- No unnecessary permissions

## 4. Out of Scope (for initial version)
- Online multiplayer / cloud sync
- Statistics across multiple games
- Advanced variants (hidden bids, tournament rules, etc.)
- iOS version

## 5. Future Enhancements
- Game history and statistics
- Export/share results
- Optional "even bids" rule enforcement
- Custom themes / card suit colors
- Widgets or quick score entry

---

*Document version: 1.0 — December 2026*
