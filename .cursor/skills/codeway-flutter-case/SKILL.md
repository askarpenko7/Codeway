---
name: codeway-flutter-case
description: Build a Flutter image processing app with smart face detection and document scanning. Covers architecture, GetX state management, ML Kit integration, all screens, and both processing flows. Use when working on the Codeway Flutter case study, image processing features, face detection, document scanning, PDF export, or project scaffolding.
---

# Codeway Flutter Case Study — Image Processing & Analysis

Build an intelligent image processing app that auto-detects content type (faces or documents) and routes through the appropriate pipeline.

## Project Setup

### Dependencies

```yaml
dependencies:
  flutter:
    sdk: flutter
  get: ^4.x                          # State management (GetX)
  google_mlkit_face_detection: ^0.x   # Face detection
  google_mlkit_text_recognition: ^0.x # Document/text detection
  hive: ^2.x                         # Local storage
  hive_flutter: ^1.x                 # Hive Flutter adapter
  image_picker: ^1.x                 # Camera/gallery capture
  image: ^4.x                        # Image manipulation (crop, grayscale)
  pdf: ^3.x                          # PDF generation
  path_provider: ^2.x                # Device file paths
  permission_handler: ^11.x          # Camera/storage permissions

dev_dependencies:
  hive_generator: ^2.x
  build_runner: ^2.x
```

### Constraints

- **State management**: GetX only. No `setState`.
- **Local storage**: Hive or SQLite for history metadata.
- **ML Kit**: `google_mlkit_face_detection` for faces, `google_mlkit_text_recognition` for documents.
- **Architecture**: Clean architecture with separation of concerns.

## Architecture

### Folder Structure

```
lib/
├── main.dart
├── app/
│   ├── bindings/              # GetX dependency bindings
│   │   ├── home_binding.dart
│   │   ├── capture_binding.dart
│   │   ├── processing_binding.dart
│   │   └── result_binding.dart
│   ├── routes/
│   │   ├── app_pages.dart
│   │   └── app_routes.dart
│   └── theme/
│       └── app_theme.dart
├── data/
│   ├── models/
│   │   └── processing_record.dart  # Hive model: type, date, paths, metadata
│   ├── repositories/
│   │   ├── history_repository.dart
│   │   └── file_repository.dart
│   └── services/
│       ├── face_detection_service.dart
│       ├── text_recognition_service.dart
│       ├── image_processing_service.dart
│       └── pdf_service.dart
├── domain/
│   ├── enums/
│   │   └── processing_type.dart    # face, document
│   └── usecases/
│       ├── detect_content_type.dart
│       ├── process_face_image.dart
│       └── process_document_image.dart
└── presentation/
    ├── controllers/
    │   ├── home_controller.dart
    │   ├── capture_controller.dart
    │   ├── processing_controller.dart
    │   └── result_controller.dart
    ├── screens/
    │   ├── home_screen.dart
    │   ├── capture_screen.dart
    │   ├── processing_screen.dart
    │   ├── result_screen.dart
    │   └── history_detail_screen.dart
    └── widgets/
        ├── history_tile.dart
        ├── before_after_view.dart
        └── processing_progress.dart
```

### Layer Responsibilities

| Layer | Responsibility |
|-------|---------------|
| **data/services** | ML Kit interaction, raw image manipulation, PDF generation |
| **data/repositories** | Hive CRUD, file I/O |
| **domain/usecases** | Orchestrate detection + processing steps |
| **presentation/controllers** | GetX controllers with reactive state (`.obs`) |
| **presentation/screens** | UI only — delegates all logic to controllers |

## Processing Flows

### Content Type Detection

Run both detectors and route by confidence:

```dart
// In DetectContentType usecase
final faces = await faceDetectionService.detect(inputImage);
final textBlocks = await textRecognitionService.detect(inputImage);

if (faces.isNotEmpty) return ProcessingType.face;
if (textBlocks.text.isNotEmpty) return ProcessingType.document;
throw NoContentDetectedException();
```

### Face Processing Flow

Steps (expose progress for each):

1. **Detect** — ML Kit Face Detection → list of `Face` with bounding boxes
2. **Crop** — Extract each face region from the original image
3. **Filter** — Apply grayscale to each cropped face
4. **Composite** — Paste filtered faces back onto original positions
5. **Save** — Write composite image to app storage
6. **Record** — Insert history entry with metadata

Key implementation notes:
- ML Kit returns `Rect` in image coordinates — handle rotation from `InputImageMetadata`.
- Use the `image` package for pixel-level crop and grayscale.
- Grayscale: `luminance = 0.299*R + 0.587*G + 0.114*B` applied to each pixel.

### Document Scanning Flow

Steps (expose progress for each):

1. **Detect text** — ML Kit Text Recognition → `RecognizedText` with block bounds
2. **Find edges** — Derive document boundary from outermost text block corners
3. **Perspective transform** — Correct skew/angle (use platform channel or image package)
4. **Crop** — Trim to detected document boundaries
5. **Enhance** — Increase contrast for readability
6. **Generate PDF** — Convert processed image to PDF using `pdf` package
7. **Save & record** — Write PDF to storage, update history

Key implementation notes:
- Edge detection: compute convex hull of all text block corners as document boundary.
- Perspective correction is complex in pure Dart — consider a platform channel to OpenCV or a simplified four-point transform.
- PDF generation: `pdf` package → `Document()` → add `Page` with `Image` widget.

## Required Screens

### 1. Home Screen

- Grid or list of `ProcessingRecord` items from Hive
- Each tile: thumbnail, processing type badge (Face/Doc), formatted date
- FAB → opens capture modal
- Swipe-to-delete or long-press menu for history items
- Tap → navigates to History Detail Screen

### 2. Image Capture Screen

- Bottom sheet with two options: **Camera** / **Gallery**
- Uses `image_picker` for both paths
- After image selected → navigate to Processing Screen

### 3. Processing Screen

- Displays original image
- Animated progress indicator
- Step description text updates reactively: "Detecting faces...", "Applying filter...", etc.
- Auto-routes to Result Screen on completion

### 4. Result Screen

- **Face flow**: Before/After comparison (swipe or side-by-side)
- **Document flow**: PDF preview with "Open PDF" button
- "Done" button saves to history and returns to Home

### 5. History Detail Screen

- Full-screen view of the processed result
- Metadata: date, processing type, file size
- For PDFs: button to open in external viewer via `open_file` or `url_launcher`

## GetX Patterns

### Controller Example

```dart
class ProcessingController extends GetxController {
  final processStep = ''.obs;
  final progress = 0.0.obs;
  final isProcessing = false.obs;
  final resultPath = Rxn<String>();

  Future<void> processImage(String imagePath) async {
    isProcessing.value = true;
    final type = await _detectContentType(imagePath);

    switch (type) {
      case ProcessingType.face:
        await _processFace(imagePath);
      case ProcessingType.document:
        await _processDocument(imagePath);
    }
    isProcessing.value = false;
  }
}
```

### Reactive UI

```dart
Obx(() => Column(
  children: [
    LinearProgressIndicator(value: controller.progress.value),
    Text(controller.processStep.value),
  ],
))
```

### Bindings

```dart
class ProcessingBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => ProcessingController(
      faceDetectionService: Get.find(),
      textRecognitionService: Get.find(),
    ));
  }
}
```

## Evaluation Priorities

The case study values **reasoning, structure, and trade-offs** over completeness or polish.

| Criterion | What Matters |
|-----------|-------------|
| **Code Quality** | Clean, readable, proper naming |
| **Architecture** | Clean architecture, separation of concerns |
| **State Management** | Proper reactive GetX patterns |
| **Image Processing** | Correct detection and transformation logic |
| **UI/UX** | Intuitive interface, smooth transitions, feedback |
| **Error Handling** | Graceful edge-case handling (no faces found, no text detected, permissions denied) |
| **Performance** | Offload heavy processing with `compute()` or isolates; never block UI |

## Error Handling Checklist

- No faces detected → show user-friendly message, offer retry
- No text/document detected → same
- Camera/storage permission denied → guide user to settings
- File I/O failure → catch, log, show snackbar
- ML Kit initialization failure → fallback message
- Large image → resize before processing to avoid OOM

## Bonus Features (pick max 2)

- **Real-time camera overlay**: Live bounding boxes for faces / edge guides for documents
- **Multi-page PDF**: Add Page → reorder via drag-and-drop → export combined PDF
- **Batch processing**: Multi-select from gallery → queue with progress
- **OCR text extraction**: Show extracted text alongside PDF, copy to clipboard, search

For detailed screen mockups and full specification, see [flutter-case.md](../../../flutter-case.md).
