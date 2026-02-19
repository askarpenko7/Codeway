# ImageFlow

Smart Face Detection & Document Scanning with Real-time Processing.

## Requirements

| Platform | Minimum Version |
|----------|----------------|
| iOS      | 17.0           |
| Android  | API 34 (Android 14) |
| Flutter  | 3.11+ (stable channel) |
| Dart     | 3.11+          |

## Architecture

The project follows **clean architecture** with feature-based module organization:

```
lib/
  app/          — App shell, routing, theme
  core/         — Shared errors, utilities, services
  features/     — Feature modules (home, capture, processing, result, history)
    <feature>/
      data/           — Repositories, data sources, models
      domain/         — Entities, use cases, repository contracts
      presentation/   — Screens, controllers (GetX), widgets
```

### Key Stack

- **State management**: GetX
- **ML**: Google ML Kit (face detection, text recognition)
- **Local storage**: Hive (processing history metadata)
- **Image processing**: `image` package
- **PDF export**: `pdf` package

## Setup

```bash
cd application
flutter pub get

# iOS (first time)
cd ios && pod install && cd ..
```

## Run

```bash
flutter run            # debug on connected device
flutter run --release  # release mode
```

## Build

```bash
flutter build ios --no-codesign   # iOS archive
flutter build apk                 # Android APK
```
