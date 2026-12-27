# Wizard Score Android

A simple Android application for tracking scores in the **Wizard** card game.

## Features (planned)

- Support for 3–6 players
- Automatic score calculation according to official Wizard rules
- Round-by-round scoring with running totals
- Dealer tracking
- Clean, modern UI built with Jetpack Compose
- Local persistence of games

## Tech Stack

- **Language**: Kotlin
- **UI**: Jetpack Compose (latest stable BOM)
- **Architecture**: MVVM + ViewModel + StateFlow
- **Persistence**: Room or DataStore (to be decided)
- **Min SDK**: 26 (Android 8.0)
- **Target SDK**: latest stable

## Scoring Rules

- Exact bid: **20 points + 10 points per trick taken**
- Missed bid: **−10 points for each trick over or under the bid**

## Getting Started

This repository currently contains documentation and requirements. The Android project structure will be added in subsequent commits.

## Requirements

See [docs/requirements.md](docs/requirements.md) for detailed functional and technical requirements.

## License

Private project — all rights reserved.
