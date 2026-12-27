# Wizard Scorekeeper

A simple, modern mobile application for **tracking scores** in the Wizard card game.

> **Important:** This is a scorekeeping tool only. It does not implement the card game itself — it replaces the paper score sheet.

## Features (planned)

- Support for 3–6 players
- Automatic score calculation according to official Wizard rules
- Round-by-round scoring with running totals
- Dealer tracking
- Clean, modern UI built with **Flutter**
- Local persistence of games
- Designed for both Android and iOS (Flutter)

## Tech Stack

- **Framework**: Flutter (latest stable)
- **Language**: Dart
- **State Management**: Riverpod or Provider (to be decided)
- **Persistence**: Hive, Isar, or SharedPreferences + JSON (to be decided)
- **Platforms**: Android + iOS

## Scoring Rules

- Exact bid: **20 points + 10 points per trick taken**
- Missed bid: **−10 points for each trick over or under the bid**

## Getting Started

This repository currently contains documentation and requirements. The Flutter project will be added in subsequent commits.

## Requirements

See [docs/requirements.md](docs/requirements.md) for detailed functional and technical requirements.

## License

Private project — all rights reserved.
