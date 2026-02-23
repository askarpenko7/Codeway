# ImageFlow

Smart Face Detection & Document Scanning with real-time processing.

## Overview
- Auto-detects faces vs documents and routes to the right flow.
- Face flow: detect -> crop -> grayscale -> composite -> save.
- Document flow: text detect -> edge detection -> crop/contrast -> PDF export.
- History with thumbnails, metadata, and detail screens.

## Screenshots
| Home | Capture | Processing |
| --- | --- | --- |
| <img src="docs/screenshots/home.png" alt="Home screen" width="260" /> | <img src="docs/screenshots/capture.png" alt="Capture modal" width="260" /> | <img src="docs/screenshots/processing.png" alt="Processing screen" width="260" /> |

| Face Result | Document Result | Error Handling |
| --- | --- | --- |
| <img src="docs/screenshots/face-result.PNG" alt="Face result screen" width="260" /> | <img src="docs/screenshots/document-result.png" alt="Document result screen" width="260" /> | <img src="docs/screenshots/error-handling.png" alt="Error handling screen" width="260" /> |

## Architecture
Clean architecture with feature-first modules and GetX state management.

```mermaid
graph TD
  Presentation --> Domain
  Data --> Domain
  Presentation --> Core
  Data --> Core
```

**Layer responsibilities**
- Presentation: screens, widgets, GetX controllers.
- Domain: use cases, models, repository contracts.
- Data: ML Kit services, image/PDF processing, Hive repositories.
- Core: shared utilities, services, and cross-cutting concerns.

## Tech Stack
| Area | Package / Tech |
| --- | --- |
| UI | Flutter 3.11+ |
| State Management | GetX (`get`) |
| ML Kit | `google_mlkit_face_detection`, `google_mlkit_text_recognition` |
| Storage | Hive (`hive`, `hive_flutter`) |
| Image Processing | `image` |
| Capture | `camera`, `image_picker` |
| PDF | `pdf` |
| Permissions | `permission_handler` |
| Files & Sharing | `path_provider`, `open_filex`, `share_plus`, `gal` |

Full dependency list lives in `application/pubspec.yaml`.

## Setup
### Prerequisites
- Flutter 3.11+ (stable channel)
- Dart 3.11+
- iOS 17+ / Android 14+ (for device testing)

### Clone
```bash
git clone https://github.com/askarpenko7/codeway.git
cd Codeway
```

### Install
```bash
cd application
flutter pub get
dart run build_runner build --delete-conflicting-outputs

# iOS (first time)
cd ios && pod install && cd ..
```

### Run
```bash
flutter run            # debug on connected device
flutter run --release  # release mode
```

### Build
```bash
flutter build ios --no-codesign
flutter build apk --debug
```

## Project Structure
```
application/
  lib/
    app/            # App shell, routing, theme
    core/           # Shared services and utilities
    design_system/  # Shared UI widgets
    features/       # Feature-first modules
      capture/
      processing/
      face_flow/
      document_flow/
      history/
    main.dart
  test/
```

## Key Design Decisions & Trade-offs
- Feature-first structure keeps each flow (capture, processing, face, document) isolated.
- GetX controllers centralize state and navigation; no `setState`.
- Heavy image processing runs off the UI thread using isolates.
- Document perspective correction is simplified to an axis-aligned crop to avoid native
  dependencies; a full homography warp would require a platform plugin.

## Bonus Features Implemented
- Real-time camera overlay with face detection boxes to help users frame faces before capture.
- OCR text extraction viewer for document results to verify scan quality and copy text.

## Known Limitations
- Perspective correction uses a bounding-rectangle crop; strong skew angles can reduce accuracy.
- OCR quality depends on lighting and text clarity from the source image.
- Multi-page PDF assembly is not implemented.
