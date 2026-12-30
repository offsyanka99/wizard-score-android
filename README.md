[![Buy Me a Coffee](https://img.shields.io/badge/Buy%20Me%20a%20Coffee-hummersoft-FFDD00?logo=buymeacoffee&logoColor=black)](https://buymeacoffee.com/hummersoft)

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
- **State Management**: Riverpod (`flutter_riverpod`)
- **Persistence**: `shared_preferences` + versioned JSON, with auto-save and past games
- **Platforms**: Android + iOS

## Scoring Rules

- Exact bid: **20 points + 10 points per trick taken**
- Missed bid: **−10 points for each trick over or under the bid**

## Getting Started

The Flutter project targets Android and iOS and uses Flutter 3.50.4 with Dart 3.14.4 (or a newer compatible stable SDK).

### Prerequisites

- Install the [Flutter SDK](https://docs.flutter.dev/get-started/install) and ensure `flutter` and `dart` are on your `PATH`.
- For Android, install Android Studio and an Android SDK with API 26 or newer.
- For iOS, use Xcode with iOS 13.0 or newer support.

### Run locally

```bash
flutter pub get
flutter run
```

The app uses Material 3 with light and dark themes following the device's system setting. Riverpod is initialized with `ProviderScope`.

### Verify

```bash
flutter analyze
flutter test
```

The initial source folders are `lib/models`, `lib/screens`, `lib/widgets`, `lib/services`, and `lib/providers`.

## Requirements

See [docs/requirements.md](docs/requirements.md) for detailed functional and technical requirements.

## License

Private project — all rights reserved.
