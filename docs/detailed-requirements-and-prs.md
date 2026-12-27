# Wizard Scorekeeper — Detailed Requirements & PR Breakdown

**Version:** 1.0  
**Date:** December 2026  
**Stack:** Flutter (latest stable ~3.50.x), Dart 3.14+  
**Purpose:** Scorekeeping tool only (not the card game itself).

This document breaks the project into discrete Pull Requests (PRs). Each PR has a clear scope, acceptance criteria, and complexity level.

**Complexity Scale:**
- **Low** — Small, straightforward change (few hours)
- **Medium** — Standard feature with some logic/UI (1–2 days)
- **High** — Non-trivial feature with state, persistence, or careful UX (several days)
- **Extra High** — Complex logic, edge cases, architecture, or significant UI polish (1+ week)

---

## Phase 0 — Project Setup

### PR-001: Initialize Flutter Project
**Complexity:** Low  
**Description:** Create a new Flutter project targeting Android and iOS. Set minimum versions, enable Material 3, configure basic theme (light/dark), and add initial folder structure (`lib/models`, `lib/screens`, `lib/widgets`, `lib/services`, `lib/providers`).

**Acceptance Criteria:**
- Project builds and runs on Android emulator/device
- Basic `main.dart` with `MaterialApp` and theme
- README updated with Flutter setup instructions

---

### PR-002: Add Core Dependencies
**Complexity:** Low  
**Description:** Add recommended packages: `flutter_riverpod`, `go_router` (or simple navigation), `hive` / `hive_flutter` or `shared_preferences` + JSON, and any UI helpers.

**Acceptance Criteria:**
- Dependencies declared and resolved
- Basic Riverpod setup (ProviderScope)

---

## Phase 1 — Core Models & Scoring Logic

### PR-010: Domain Models
**Complexity:** Medium  
**Description:** Define pure Dart models:
- `Player` (id, name)
- `RoundEntry` (bid, actual, roundScore)
- `Game` (players, rounds, currentRound, dealerIndex, totals)

**Acceptance Criteria:**
- Models are immutable where practical
- Basic unit tests for model construction

---

### PR-011: Scoring Engine
**Complexity:** Medium  
**Description:** Pure functions for official Wizard scoring:
- Exact bid: `20 + actual * 10`
- Miss: `-10 * |bid - actual|`
- Running total calculation
- Validation (bids/actuals within round limits)

**Acceptance Criteria:**
- Unit tests covering exact, over, under, zero-bid cases
- No UI dependency

---

## Phase 2 — Game Setup

### PR-020: New Game Screen
**Complexity:** Medium  
**Description:** Screen to create a game: number of players (3–6), player name inputs, optional starting dealer.

**Acceptance Criteria:**
- Validation (non-empty names, correct player count)
- Navigates to scoring screen with initialized Game
- Responsive layout

---

### PR-021: Game Length Logic
**Complexity:** Low  
**Description:** Automatically determine number of rounds based on player count (20/15/12/10). Allow override later.

**Acceptance Criteria:**
- Correct round count set on game creation

---

## Phase 3 — Scoring Screen (Core)

### PR-030: Round Entry UI
**Complexity:** High  
**Description:** Main scoring screen. For current round show all players with Bid and Actual number inputs (steppers or numeric fields). Display calculated round score and running total live.

**Acceptance Criteria:**
- Inputs update scores immediately
- Large touch targets
- Clear visual hierarchy
- Supports 3–6 players without clutter

---

### PR-031: Dealer Indicator & Round Navigation
**Complexity:** Medium  
**Description:** Show current dealer. Buttons to go to next/previous round. Prevent advancing if data incomplete (optional soft warning).

**Acceptance Criteria:**
- Dealer rotates correctly
- Can move between rounds and edit previous ones

---

### PR-032: Standings & Final Results
**Complexity:** Medium  
**Description:** Summary view of current standings. End-of-game screen showing winner(s) and final scores.

**Acceptance Criteria:**
- Sorted by score
- Clear winner indication (ties handled)

---

## Phase 4 — Persistence & Polish

### PR-040: Local Persistence
**Complexity:** High  
**Description:** Save/load current game and list of past games using Hive or equivalent. Auto-save on changes.

**Acceptance Criteria:**
- Game survives app restart
- Ability to resume or start new

---

### PR-041: Theme & UI Polish
**Complexity:** Medium  
**Description:** Full light/dark theme, consistent typography, spacing, animations for score changes, empty states, and error feedback.

**Acceptance Criteria:**
- Pleasant modern look on both platforms
- Follows Material 3 guidelines with custom flavor

---

### PR-042: Edit & Undo Safety
**Complexity:** Medium  
**Description:** Allow editing any previous round. Confirmation on destructive actions (new game, delete).

**Acceptance Criteria:**
- No data loss on accidental navigation

---

## Phase 5 — Nice-to-haves (Optional / Later)

### PR-050: Game History List
**Complexity:** Medium  
**Description:** Screen listing previous games with date, players, and winner.

**Acceptance Criteria:**
- Can view and optionally delete old games

---

### PR-051: Export / Share Results
**Complexity:** Low  
**Description:** Share final standings as text or simple image.

**Acceptance Criteria:**
- Uses platform share sheet

---

### PR-052: Optional Rules (Even Bids, Trump Note)
**Complexity:** Medium  
**Description:** Toggle for “no even total bids” warning. Field to note trump suit.

**Acceptance Criteria:**
- Optional and non-blocking

---

## Summary of Complexity

| Phase              | PRs          | Dominant Complexity |
|--------------------|--------------|---------------------|
| Setup              | 001–002      | Low                 |
| Models & Logic     | 010–011      | Medium              |
| Setup Screens      | 020–021      | Medium              |
| Core Scoring UI    | 030–032      | High                |
| Persistence & Polish | 040–042  | High / Medium       |
| Nice-to-haves      | 050–052      | Medium / Low        |

**Recommended order:** Follow PR numbers. Core value is delivered by PR-030 + PR-011.

---

*This breakdown is intended as a living document. Adjust scopes as implementation progresses.*
