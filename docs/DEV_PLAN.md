<!-- Filename: DEV_PLAN.md -->

# ImageFlow Development Plan

**Project:** ImageFlow -- Smart Face Detection & Document Scanning with Real-time Processing
**Architecture:** Clean Architecture (domain / data / presentation) with GetX
**Source of Truth:** `docs/flutter-case.md`, `docs/figma-mockups/v6-screens.html`, existing codebase in `application/lib/`

---

## Current State Assessment

### Already Implemented
- [x] Flutter project scaffold (`application/`) with pubspec, Android/iOS configs
- [x] `GetMaterialApp` entry point (`lib/app/app.dart`) with GetX routing shell
- [x] Route constants defined: `/`, `/capture`, `/processing`, `/result`, `/history-detail`
- [x] Hive initialization in `main.dart`
- [x] `StorageService` abstract class with `openHistoryBox()` returning `Box<Map>`
- [x] `FilePaths` utility with `processedImagesDir` and `pdfDir` directory helpers
- [x] `Failure` base class + `ProcessingFailure`, `StorageFailure` subclasses
- [x] Placeholder home screen wired to `/` route
- [x] Dependencies in pubspec: `get`, `hive`, `hive_flutter`, `camera`, `image_picker`, `image`, `google_mlkit_face_detection`, `google_mlkit_text_recognition`, `pdf`, `path_provider`, `path`

### Not Yet Implemented
- Design system (colors, typography, spacing tokens, reusable widgets)
- All feature screens (Home, Capture, Camera, Processing, Results, History Detail)
- History data model and Hive persistence layer
- Image capture flow (camera + gallery)
- Face processing pipeline (ML Kit face detection, crop, B&W, composite)
- Document processing pipeline (ML Kit text recognition, edge detection, PDF export)
- GetX controllers and bindings for all features
- Error, empty, and loading states
- File storage organization for originals/processed/thumbnails/PDFs
- Deletion flow (swipe-to-delete, confirmation sheet, snackbar)
- Full-screen face preview with pinch-to-zoom and B&W toggle

### Bonus Features Selected
1. **OCR Text Extraction** -- Show extracted text alongside PDF, copy to clipboard (leverages existing ML Kit text recognition dependency; low incremental cost)
2. **Real-time Camera Overlay** -- Live bounding boxes for faces during camera preview (demonstrates advanced Flutter skills; high visual impact for demo)

---

## M1: Design System & Theme

**Objective:** Establish all visual tokens and reusable widgets matching v6 Figma mockups so every subsequent screen can compose from them.
**Dependencies:** None
**Estimated Complexity:** Medium

### Tasks

#### Tokens
- [x] Create `lib/design_system/tokens/colors.dart` with all color constants from v6: background `#1A1A24`, surface `#232432`, surfaceContainer `#28283B`, surfaceContainerHigh `#2A2A3A`, surfaceDim `#22222E`, primary `#EC6470`, primaryLight `#EC6971`, primaryDark `#EB546D`, textPrimary `#FFFFFF`, textSecondary `#6B6A75`, divider `#353543`, error `#CF6679`
  - Acceptance: `AppColors.primary` returns `Color(0xFFEC6470)` and all tokens are accessible as static constants
- [x] Create `lib/design_system/tokens/spacing.dart` with spacing scale: 4, 8, 12, 16, 20, 24, 28, 32, 48
  - Acceptance: `AppSpacing.md` returns `16.0`
- [x] Create `lib/design_system/tokens/radii.dart` with border radius values: xs=8, sm=12, md=16, lg=20, xl=28, full=999
  - Acceptance: `AppRadii.sm` returns `BorderRadius.circular(12)`
- [x] Create `lib/design_system/tokens/typography.dart` with text styles using SF Pro Display: page title (22px/700), tile title (14px/500), tile date (12px/400 secondary), body (14px/400), button label (16px/600), sheet title (18px/600), caption (13px/400 secondary), small label (11px/500 secondary), section caption (12px/500)
  - Acceptance: `AppTypography.pageTitle` returns a `TextStyle` with fontSize 22 and fontWeight w700
- [x] Create `lib/design_system/tokens/gradients.dart` with `primaryGradient` (135deg from primaryDark to primaryLight)
  - Acceptance: `AppGradients.primary` returns a `LinearGradient`
- [x] Create `lib/design_system/tokens/shadows.dart` with FAB shadow (`0 6px 20px rgba(236,100,112,0.4)`) and handle shadow
  - Acceptance: `AppShadows.fab` returns a `BoxShadow` list

#### Theme
- [x] Update `lib/app/theme.dart` to build a dark `ThemeData` using the design tokens: scaffoldBackground = `#1A1A24`, useMaterial3 = true, colorScheme from seed primary `#EC6470` with dark brightness, apply text theme from typography tokens
  - Acceptance: App renders with dark background `#1A1A24` and primary accent `#EC6470`

#### Reusable Widgets
- [x] Create `lib/design_system/widgets/app_top_bar.dart` -- top bar with optional back button (36px circle, `rgba(255,255,255,0.06)` background, chevron icon), title text, optional trailing action icon; 14px gap between back button and title
  - Acceptance: Widget renders back button + title matching v6 "Top Bar - Back + Title" component
- [x] Create `lib/design_system/widgets/app_primary_button.dart` -- 52px height, full width, gradient background, rounded full, 16px/600 white text
  - Acceptance: Button matches v6 "Primary" button appearance
- [x] Create `lib/design_system/widgets/app_secondary_button.dart` -- 52px height, full width, transparent bg, 1.5px divider border, rounded full; danger variant with error border/text color
  - Acceptance: Both normal and danger variants match v6 mockup
- [x] Create `lib/design_system/widgets/app_text_button.dart` -- 44px height, no background, textSecondary color, 15px/600
  - Acceptance: Matches v6 "Text" button component
- [x] Create `lib/design_system/widgets/app_history_tile.dart` -- row with 48x48 rounded-xs thumbnail, title + date column, trailing chevron; surface background, rounded-md; accepts `onTap`, `onDismissed` for swipe-to-delete
  - Acceptance: Tile renders with thumbnail, title "Face Processed", date "Jan 14, 2026", chevron; swiping left reveals red delete background
- [x] Create `lib/design_system/widgets/app_option_tile.dart` -- row with 36x36 icon box, 16px/500 label; surfaceContainer background, rounded-sm
  - Acceptance: Tile renders icon + label matching v6 "Option Tile"
- [x] Create `lib/design_system/widgets/app_bottom_sheet.dart` -- helper function to show a modal bottom sheet with handle bar (36x4px, divider color), rounded-lg top corners, surface background, padding 24px horizontal / 48px bottom
  - Acceptance: `showAppBottomSheet(context, child)` displays sheet matching v6 style
- [x] Create `lib/design_system/widgets/app_progress_bar.dart` -- 4px track (surfaceContainer), gradient fill, border-radius 2px; accepts `double progress` 0.0..1.0
  - Acceptance: At 0.4 progress, fill covers 40% of track width
- [x] Create `lib/design_system/widgets/app_state_icon.dart` -- 80px circle with muted (surface bg) or error (`rgba(207,102,121,0.12)` bg) variant, centered SVG/icon child
  - Acceptance: `AppStateIcon.muted(child: Icon(...))` renders matching v6 "Muted State"
- [x] Create `lib/design_system/widgets/app_action_bar.dart` -- horizontal row of action items (Share, Save, Delete); each item is a 44px circle icon on surface bg + 11px label; delete uses error color
  - Acceptance: Action bar renders three items matching v6 "Action Bar"
- [x] Create `lib/design_system/widgets/app_fab.dart` -- 60px circle, gradient background, FAB shadow, positioned bottom-right, "+" icon
  - Acceptance: FAB renders matching v6 with box shadow
- [x] Create `lib/design_system/widgets/app_pdf_badge.dart` -- 100x100px container with `rgba(236,100,112,0.10)` background, 1.5px primary-40% border, rounded-md, centered PDF file icon
  - Acceptance: Badge matches v6 "PDF Badge" component
- [x] Create `lib/design_system/widgets/app_snackbar.dart` -- success snackbar with surfaceContainerHigh background, rounded-sm, checkmark icon in primary, message text
  - Acceptance: `showAppSnackbar(context, 'Item deleted')` displays matching v6 deletion success snackbar

### Verification
- [x] All tokens importable from `lib/design_system/tokens/` barrel export
- [x] All widgets importable from `lib/design_system/widgets/` barrel export
- [x] App launches with correct dark theme, primary accent visible

---

## M2: Architecture & Core Infrastructure

**Objective:** Set up DI pattern, routing with bindings, file storage conventions, and Hive data model so features can plug into a working skeleton.
**Dependencies:** M1 (theme must exist for screens to render)
**Estimated Complexity:** Medium

### Tasks

#### Data Model
- [x] Create `lib/features/history/domain/entities/history_item.dart` with entity class: `id` (String, UUID), `type` (ProcessingType enum: face/document), `title` (String), `createdAt` (DateTime), `inputImagePath` (String), `outputImagePath` (String?), `thumbnailPath` (String?), `pdfPath` (String?), `fileSizeBytes` (int?), `metadata` (Map<String, dynamic>?)
  - Acceptance: Entity is a plain Dart class with `const` constructor and `copyWith`
- [x] Create `lib/features/history/domain/enums/processing_type.dart` with `ProcessingType { face, document }`
  - Acceptance: Enum exists with two values
- [x] Create `lib/features/history/data/models/history_item_model.dart` as Hive-compatible model with `@HiveType` annotation, `TypeAdapter` (typeId 0), and `toEntity()` / `fromEntity()` mappers
  - Acceptance: `flutter pub run build_runner build` generates adapter without errors
- [x] Create `lib/features/history/data/mappers/history_item_mapper.dart` with static `toModel(HistoryItem)` and `toEntity(HistoryItemModel)` methods
  - Acceptance: Round-trip conversion preserves all fields

#### Repository Pattern
- [x] Create `lib/features/history/domain/repositories/history_repository.dart` abstract interface with methods: `Future<List<HistoryItem>> getAll()`, `Future<HistoryItem?> getById(String id)`, `Future<void> save(HistoryItem item)`, `Future<void> delete(String id)`, `Stream<List<HistoryItem>> watchAll()`
  - Acceptance: Abstract class compiles with all method signatures
- [x] Create `lib/features/history/data/repositories/history_repository_impl.dart` implementing `HistoryRepository` using Hive box, with proper adapter registration
  - Acceptance: CRUD operations work against Hive box; `watchAll()` emits on changes

#### File Storage
- [x] Expand `lib/core/utils/file_paths.dart` to include `originalsDir`, `processedDir`, `thumbnailsDir`, `pdfsDir` under `imageflow/` app documents subdirectory
  - Acceptance: Four directories created lazily under app documents path
- [x] Create `lib/core/services/file_storage_service.dart` with methods: `Future<String> saveOriginal(String sourcePath)`, `Future<String> saveProcessed(Uint8List bytes, String filename)`, `Future<String> savePdf(Uint8List bytes, String filename)`, `Future<String> saveThumbnail(Uint8List bytes, String filename)`, `Future<void> deleteFiles(List<String> paths)`
  - Acceptance: Each method copies/writes file to correct directory and returns absolute path; deleteFiles removes all listed files

#### DI & Routing
- [x] Create `lib/core/bindings/initial_binding.dart` extending `Bindings` that registers `HistoryRepositoryImpl` and `FileStorageService` as lazy singletons via `Get.lazyPut`
  - Acceptance: `Get.find<HistoryRepository>()` resolves after binding runs
- [x] Update `lib/main.dart` to register Hive type adapters for `HistoryItemModel` and `ProcessingType` before `Hive.initFlutter()`, then open history box
  - Acceptance: App starts without Hive adapter errors
- [x] Update `lib/app/app.dart` to set `initialBinding: InitialBinding()`
  - Acceptance: Core services are available via GetX DI at app start
- [x] Update `lib/app/routes.dart` to register all GetPage entries with proper bindings: home, capture (not a page -- modal from home), camera, processing, faceResult, documentResult, historyDetail, fullScreenPreview
  - Acceptance: All named routes resolve without errors; each page has its own binding

#### Permissions
- [x] Create `lib/core/services/permission_service.dart` with methods: `Future<bool> requestCamera()`, `Future<bool> requestPhotos()`, `Future<void> openAppSettings()`; uses `permission_handler` package or manual platform channel
  - Acceptance: Permission requests return boolean grant status
- [x] Add `permission_handler` to pubspec.yaml (or document manual approach using existing camera plugin permissions)
  - Acceptance: Permission dependency available

> Assumption: The `camera` plugin handles its own camera permission request on first use. A dedicated permission service is still useful for pre-checking and for the "Open Settings" recovery flow on the camera-no-permission screen.

### Verification
- [x] App launches with InitialBinding, Hive box opens, `Get.find<HistoryRepository>()` works
- [x] All routes defined and navigable (even if screens are placeholder)
- [x] File storage directories created on first access

---

## M3: History (Home Screen + Detail Screen + Storage)

**Objective:** Build the Home screen with live history list, swipe-to-delete, empty state, and History Detail screen for viewing past results.
**Dependencies:** M1 (design system), M2 (data model, repository, routing)
**Estimated Complexity:** Medium

### Tasks

#### Home Screen
- [x] Create `lib/features/history/presentation/controllers/home_controller.dart` extending `GetxController` with: `RxList<HistoryItem> items`, `RxBool isLoading`, `onInit()` that loads and watches history via repository, `deleteItem(String id)` that removes from repo + deletes associated files
  - Acceptance: Controller loads items reactively; adding/removing items updates the RxList
- [x] Create `lib/features/history/presentation/bindings/home_binding.dart` that puts `HomeController`
  - Acceptance: Binding compiles and registers controller
- [x] Create `lib/features/history/presentation/screens/home_screen.dart` with: AppTopBar (title "ImageFlow", no back button), `Obx` list of `AppHistoryTile` widgets, `AppFab` that opens capture modal, empty state when list is empty (matching v6: state icon muted, "No images yet", "Capture a photo..." text, "Get Started" primary button)
  - Acceptance: Screen shows history tiles or empty state; FAB is positioned bottom-right
- [x] Implement swipe-to-delete on history tiles using `Dismissible` with red background and trash icon matching v6 "Swipe Delete" design; on dismiss, show delete confirmation bottom sheet
  - Acceptance: Swiping left reveals red trash action; releasing triggers confirmation sheet
- [x] Implement delete confirmation bottom sheet matching v6: handle, "Delete this item?" title, description text, "Delete Permanently" danger button, "Cancel" button; on confirm: delete from repository, navigate back to home, show success snackbar "Item deleted"
  - Acceptance: Full deletion flow works end-to-end with snackbar confirmation

#### History Detail Screen
- [ ] Create `lib/features/history/presentation/controllers/history_detail_controller.dart` with: `Rx<HistoryItem?> item`, `onInit()` loads item by ID from route arguments, `deleteItem()` method
  - Acceptance: Controller loads correct item from arguments
- [ ] Create `lib/features/history/presentation/bindings/history_detail_binding.dart`
  - Acceptance: Binding registers controller
- [ ] Create `lib/features/history/presentation/screens/history_detail_screen.dart` that renders differently based on `item.type`:
  - **Face:** AppTopBar "Face Result", date label, Before/After slider (reuse from M8), action bar (Share/Save/Delete), no Done button (already saved)
  - **Document:** AppTopBar "PDF Created", PDF badge, document title, metadata ("1 page - 245 KB - Jan 14, 2026"), action bar, "Open PDF" primary button
  - Acceptance: Face items show before/after comparison; document items show PDF badge + metadata
- [ ] Implement "Open PDF" button that opens the PDF file using platform default viewer (use `open_file` or `url_launcher` package)
  - Acceptance: Tapping "Open PDF" opens the generated PDF in system viewer
- [ ] Implement Share action using `share_plus` package to share the result image or PDF file
  - Acceptance: Share sheet opens with correct file attached
- [ ] Implement Save action to save result image to device photo gallery using `image_gallery_saver` or `gal` package
  - Acceptance: Image saved to gallery with confirmation

> Assumption: Packages `share_plus`, `open_file` (or equivalent), and `image_gallery_saver` (or equivalent) need to be added to pubspec.yaml. The exact packages will be determined during implementation based on compatibility.

### Verification
- [ ] Home screen displays history items sorted by date (newest first)
- [ ] Empty state shown when no items exist
- [ ] Tapping a tile navigates to History Detail with correct data
- [ ] Swipe-to-delete and confirmation flow work end-to-end
- [ ] History persists across app restarts (kill + relaunch)

---

## M4: Capture Flow (Modal + Camera + Gallery)

**Objective:** Build the capture entry point (bottom sheet modal), camera screen with viewfinder, and gallery picker integration.
**Dependencies:** M1 (design system), M2 (routing, permissions), M3 (Home screen to launch from)
**Estimated Complexity:** High

### Tasks

#### Capture Modal
- [ ] Create `lib/features/capture/presentation/screens/capture_modal.dart` as a bottom sheet widget with: "Choose Source" title, Camera option tile (camera icon + "Camera" label), Gallery option tile (image icon + "Gallery" label); uses AppBottomSheet, AppOptionTile
  - Acceptance: Modal displays two options matching v6 "Capture Modal" design
- [ ] Wire FAB on Home screen to `showAppBottomSheet` displaying `CaptureModal`; Camera option navigates to camera screen; Gallery option opens `ImagePicker.pickImage(source: ImageSource.gallery)` and navigates to processing with selected path
  - Acceptance: FAB opens modal; Gallery option opens system picker and navigates to processing on selection

#### Camera Screen
- [ ] Create `lib/features/capture/presentation/controllers/camera_controller.dart` (name: `AppCameraController` to avoid conflict with Flutter's CameraController) extending `GetxController` with: camera initialization, `RxBool isFlashOn`, `RxBool isFrontCamera`, `takePicture()` returning file path, `toggleFlash()`, `flipCamera()`, `dispose()` cleanup
  - Acceptance: Camera preview initializes on controller init; flash and flip toggle work
- [ ] Create `lib/features/capture/presentation/bindings/camera_binding.dart`
  - Acceptance: Binding registers camera controller
- [ ] Create `lib/features/capture/presentation/screens/camera_screen.dart` with: edge-to-edge camera preview (CameraPreview widget), top overlay bar (back button left, flash toggle right), bottom overlay bar (gallery preview thumbnail left, shutter button center, camera flip button right); dark gradient overlays matching v6
  - Acceptance: Screen matches v6 "Camera" design with all controls functional
- [ ] Implement camera permission check on screen init: if denied, show "Camera Access Required" state matching v6 (state icon, "Camera Access Required" title, description, "Open Settings" primary button, "Use Gallery Instead" secondary button)
  - Acceptance: No-permission state renders matching v6; "Open Settings" opens app settings; "Use Gallery Instead" opens gallery picker
- [ ] Implement shutter button: takes picture, saves to temp file, navigates to processing screen with image path argument
  - Acceptance: Tapping shutter captures photo and navigates to processing
- [ ] Implement gallery preview thumbnail in camera bottom bar: shows most recent photo from gallery (or placeholder icon if none); tapping opens gallery picker
  - Acceptance: Thumbnail shows latest gallery image; tap opens picker

> Assumption: The gallery preview thumbnail in the camera bottom bar will show a placeholder icon rather than the actual latest gallery photo, since accessing gallery thumbnails requires additional permissions and complexity. This can be enhanced later.

### Verification
- [ ] Camera preview displays full-screen with correct overlay layout
- [ ] Flash toggle, camera flip, and shutter all function correctly
- [ ] Gallery picker returns image path and navigates to processing
- [ ] Permission-denied state shows with recovery options
- [ ] Camera resources properly disposed when leaving screen

---

## M5: Processing Orchestrator

**Objective:** Build the processing screen that auto-detects content type (face vs document), shows progress, and routes to the correct pipeline.
**Dependencies:** M2 (routing), M4 (provides image path input)
**Estimated Complexity:** Medium

### Tasks

#### Content Detection
- [ ] Create `lib/features/processing/domain/models/processing_step.dart` enum with values: `detecting`, `analyzing`, `cropping`, `filtering`, `compositing`, `edgeDetecting`, `transforming`, `enhancing`, `generatingPdf`, `saving`; each with a `label` getter (e.g., "Detecting content...", "Cropping face region...")
  - Acceptance: Each enum value returns a human-readable step label
- [ ] Create `lib/features/processing/domain/models/processing_result.dart` with fields: `ProcessingType type`, `String inputPath`, `String outputPath`, `String? thumbnailPath`, `String? pdfPath`, `Map<String, dynamic> metadata`
  - Acceptance: Class compiles with all fields
- [ ] Create `lib/features/processing/data/services/content_detector.dart` with method `Future<ProcessingType> detect(String imagePath)` that runs both ML Kit face detection and text recognition, returns `face` if faces found, `document` if text found (with faces taking priority if both detected)
  - Acceptance: Given an image with a face, returns `ProcessingType.face`; given a document image, returns `ProcessingType.document`

#### Processing Controller
- [ ] Create `lib/features/processing/presentation/controllers/processing_controller.dart` extending `GetxController` with: `Rx<ProcessingStep> currentStep`, `RxDouble progress` (0.0-1.0), `RxBool isCancelled`, `RxBool hasError`, `Rx<String> errorMessage`, `RxString errorType` (for distinguishing "no faces" vs "no text" vs generic error); `start(String imagePath)` method that: detects content type, runs appropriate pipeline, updates progress at each step, navigates to result screen on completion
  - Acceptance: Controller drives the processing flow with observable progress updates
- [ ] Create `lib/features/processing/presentation/bindings/processing_binding.dart`
  - Acceptance: Binding registers controller

#### Processing Screen UI
- [ ] Create `lib/features/processing/presentation/screens/processing_screen.dart` matching v6: centered image thumbnail (120x120, surface bg, rounded-md), "Processing..." title (22px/700), progress bar, step label (13px, textSecondary), "Cancel" text button
  - Acceptance: Screen renders matching v6 "Processing" design with animated progress
- [ ] Implement Cancel button: sets `isCancelled = true`, stops pipeline, navigates back to home
  - Acceptance: Cancel stops processing and returns to home
- [ ] Implement processing error state matching v6 "Processing - Error": error state icon, "Processing Failed" title, description, "Retry" primary button, "Pick Another Image" secondary button, "Go Home" text button
  - Acceptance: On processing failure, error state displays with all three action buttons
- [ ] Implement "No Faces Detected" state matching v6: muted state icon (person with slash), title, "Try a photo with clear, visible faces." description, "Try Another Photo" primary button, "Scan as Document" secondary button, "Go Home" text button
  - Acceptance: When face detection finds zero faces, this state displays; "Scan as Document" re-runs as document pipeline
- [ ] Implement "No Text Found" state matching v6: muted state icon (document with slash), title, description, "Try Another Photo" primary button, "Process as Face" secondary button, "Go Home" text button
  - Acceptance: When text recognition finds no text, this state displays; "Process as Face" re-runs as face pipeline

### Verification
- [ ] Processing screen shows progress bar advancing through steps
- [ ] Content auto-detection correctly identifies face vs document images
- [ ] Cancel stops processing and navigates home
- [ ] All three error states (generic, no faces, no text) display correctly with working action buttons
- [ ] "Scan as Document" / "Process as Face" fallback buttons trigger correct pipeline

---

## M6: Face Flow Implementation

**Objective:** Implement the full face processing pipeline: ML Kit face detection, crop, B&W filter, composite, and save.
**Dependencies:** M2 (file storage), M5 (processing orchestrator)
**Estimated Complexity:** High

### Tasks

#### Domain Layer
- [ ] Create `lib/features/face_flow/domain/models/detected_face.dart` with fields: `Rect boundingBox`, `double confidence`
  - Acceptance: Model compiles; can hold face detection results
- [ ] Create `lib/features/face_flow/domain/usecases/detect_faces_usecase.dart` with method `Future<List<DetectedFace>> call(String imagePath)` that uses ML Kit `FaceDetector` to find faces and returns bounding rectangles
  - Acceptance: Given an image with faces, returns non-empty list of `DetectedFace` with valid bounding boxes

#### Data/Service Layer
- [ ] Create `lib/features/face_flow/data/services/face_processing_service.dart` with method `Future<ProcessingResult> process(String imagePath, {void Function(ProcessingStep, double)? onProgress})` that orchestrates the full pipeline:
  1. Detect faces (update progress to 0.2)
  2. For each face: crop bounding rectangle from original (0.4)
  3. Apply grayscale filter to each cropped face region (0.6)
  4. Composite filtered faces back onto original image (0.8)
  5. Generate thumbnail (0.9)
  6. Save output image + thumbnail via FileStorageService (1.0)
  - Acceptance: Given a face image, produces a composite where face regions are B&W and background is original color
- [ ] Implement face cropping in an isolate using `compute()` -- extract face bounding rect from `dart:ui` Image or `image` package Image
  - Acceptance: Cropping runs off main thread; no UI jank during processing
- [ ] Implement grayscale filter in an isolate using `image` package: convert cropped face pixels to luminance-weighted grayscale
  - Acceptance: Cropped face region is converted to B&W
- [ ] Implement compositing: paste grayscale face crops back onto original image at correct bounding rect positions
  - Acceptance: Output image has B&W face regions with color background preserved
- [ ] Implement thumbnail generation: resize output to max 200px on longest side, save as JPEG
  - Acceptance: Thumbnail file is <= 200px and exists on disk

### Verification
- [ ] Face detection returns correct bounding boxes for test images with 1, 2, and 0 faces
- [ ] B&W filter produces visually correct grayscale output
- [ ] Composite image has B&W faces on color background
- [ ] All heavy operations run in isolates (verified by no frame drops during processing)
- [ ] Output files (processed image + thumbnail) saved to correct directories

---

## M7: Document Flow Implementation

**Objective:** Implement document processing pipeline: ML Kit text recognition, edge detection, perspective correction, contrast enhancement, and PDF export.
**Dependencies:** M2 (file storage), M5 (processing orchestrator)
**Estimated Complexity:** High

### Tasks

#### Domain Layer
- [ ] Create `lib/features/document_flow/domain/models/detected_document.dart` with fields: `List<Offset> corners` (4 corner points), `String recognizedText`, `List<TextBlock> textBlocks`
  - Acceptance: Model can hold edge detection + OCR results
- [ ] Create `lib/features/document_flow/domain/usecases/recognize_text_usecase.dart` with method `Future<RecognizedText> call(String imagePath)` using ML Kit `TextRecognizer`
  - Acceptance: Given a document image, returns recognized text with block positions

#### Data/Service Layer
- [ ] Create `lib/features/document_flow/data/services/edge_detection_service.dart` with method `Future<List<Offset>> detectEdges(String imagePath)` that identifies document corners using text block bounding boxes as heuristic (convex hull of all text blocks)
  - Acceptance: Returns 4 corner points approximating document boundaries
- [ ] Create `lib/features/document_flow/data/services/perspective_transform_service.dart` with method `Future<Uint8List> transform(String imagePath, List<Offset> corners)` that applies perspective correction to straighten the document; runs in isolate
  - Acceptance: Output image has corrected perspective (rectangular document)
- [ ] Create `lib/features/document_flow/data/services/contrast_enhancement_service.dart` with method `Future<Uint8List> enhance(Uint8List imageBytes)` that improves readability via brightness/contrast adjustment; runs in isolate
  - Acceptance: Output image has improved text contrast
- [ ] Create `lib/features/document_flow/data/services/pdf_generation_service.dart` with method `Future<String> generatePdf(Uint8List processedImageBytes, String title)` that creates a single-page PDF containing the processed image, saves to pdfsDir, returns file path
  - Acceptance: Generated PDF opens correctly and contains the processed document image
- [ ] Create `lib/features/document_flow/data/services/document_processing_service.dart` as orchestrator with method `Future<ProcessingResult> process(String imagePath, {void Function(ProcessingStep, double)? onProgress})`:
  1. Recognize text (0.15)
  2. Detect edges from text blocks (0.3)
  3. Perspective transform (0.5)
  4. Contrast enhancement (0.65)
  5. Generate PDF (0.8)
  6. Generate thumbnail (0.9)
  7. Save all files (1.0)
  - Acceptance: Full pipeline produces a PDF and processed image from a document photo

> Assumption: True perspective transform requires matrix math with the `image` package. A reasonable simplification for the case study is to crop to the detected document bounds and apply contrast enhancement, noting in comments where a full four-point perspective warp would be implemented.

### Verification
- [ ] Text recognition returns text content from document images
- [ ] Edge detection identifies approximate document boundaries
- [ ] PDF is generated and can be opened by an external viewer
- [ ] All heavy operations run in isolates
- [ ] Output files (processed image + PDF + thumbnail) saved to correct directories

---

## M8: Result Screens

**Objective:** Build Face Result and Document Result screens with all interactive elements, and the full-screen face preview.
**Dependencies:** M1 (design system), M6 (face flow produces output), M7 (document flow produces output)
**Estimated Complexity:** High

### Tasks

#### Before/After Slider Widget
- [ ] Create `lib/design_system/widgets/before_after_slider.dart` -- custom widget with: two stacked images (original + processed), draggable vertical divider line (3px white) with 36px circle handle containing left/right chevron arrows, clip-path on "after" layer based on slider position; expand icon button (36px circle, semi-transparent bg, blur backdrop) in bottom-right corner
  - Acceptance: Dragging handle moves divider; before image visible on left, after on right; 3:4 aspect ratio container matching v6

#### Face Result Screen
- [ ] Create `lib/features/face_flow/presentation/controllers/face_result_controller.dart` with: `Rx<ProcessingResult?> result`, `RxBool isSaved` (false for new result, true from history), methods for share/save/delete actions
  - Acceptance: Controller exposes result data and action methods
- [ ] Create `lib/features/face_flow/presentation/bindings/face_result_binding.dart`
  - Acceptance: Binding registers controller
- [ ] Create `lib/features/face_flow/presentation/screens/face_result_screen.dart` matching v6: AppTopBar "Face Result" with back button, date label (13px, textSecondary), BeforeAfterSlider with original and processed images, ActionBar (Share/Save/Delete), "Done" primary button at bottom (only shown for new results, not from history)
  - Acceptance: Screen matches v6 "Face Result" design; "Done" saves to history and navigates to home
- [ ] Implement "Done" button: creates HistoryItem entity, saves via repository, navigates to home
  - Acceptance: Tapping Done saves item and returns to home; item appears in history list

#### Full-Screen Face Preview
- [ ] Create `lib/features/face_flow/presentation/controllers/preview_controller.dart` with: `RxBool isBwEnabled` (toggle state), image paths for original and processed
  - Acceptance: Controller manages B&W toggle state
- [ ] Create `lib/features/face_flow/presentation/screens/full_screen_preview.dart` matching v6: dark background (#0A0A10), image displayed with `InteractiveViewer` for pinch-to-zoom, top overlay bar (back button left, share + save icon buttons right) with gradient, bottom overlay bar with "B&W Filter" toggle switch, zoom level indicator ("2.0x" pill) shown during zoom
  - Acceptance: Screen shows image full-screen; pinch-to-zoom works; B&W toggle switches between original and processed images
- [ ] Implement B&W toggle matching v6: toggle track (48x28px), knob slides left/right; off = surfaceContainer track, on = primary track; toggling swaps displayed image between original and processed
  - Acceptance: Toggle animation matches v6; image swaps between color and B&W
- [ ] Wire expand icon on BeforeAfterSlider to navigate to full-screen preview
  - Acceptance: Tapping expand icon opens full-screen preview with correct images

#### Document Result Screen
- [ ] Create `lib/features/document_flow/presentation/controllers/document_result_controller.dart` with: `Rx<ProcessingResult?> result`, `RxBool isSaved`, methods for share/save/delete/openPdf actions
  - Acceptance: Controller exposes result data and action methods
- [ ] Create `lib/features/document_flow/presentation/bindings/document_result_binding.dart`
  - Acceptance: Binding registers controller
- [ ] Create `lib/features/document_flow/presentation/screens/document_result_screen.dart` matching v6: AppTopBar "PDF Created" with back button, centered PDF badge, document title (22px/700), metadata line ("1 page - {size} KB"), ActionBar (Share/Save/Delete), "Open PDF" primary button at bottom; "Done" button variant for new results
  - Acceptance: Screen matches v6 "Document Result" design; metadata shows actual file size

### Verification
- [ ] Before/After slider is draggable and clips images correctly
- [ ] Face Result screen displays with all elements matching v6
- [ ] Full-screen preview supports pinch-to-zoom and B&W toggle
- [ ] Document Result screen displays PDF metadata correctly
- [ ] "Done" button saves to history; "Open PDF" opens external viewer
- [ ] Share/Save/Delete actions work from both result screens

---

## M9: OCR Text Extraction (Bonus Feature 1)

**Objective:** Display extracted text alongside document PDF results, with copy-to-clipboard functionality.
**Dependencies:** M7 (document flow provides recognized text), M8 (document result screen)
**Estimated Complexity:** Low

### Tasks

- [ ] Extend `ProcessingResult` to include `String? extractedText` field populated during document processing
  - Acceptance: Document processing results include extracted text string
- [ ] Add an "Extracted Text" expandable section below the PDF badge on the Document Result screen: tap to expand/collapse, shows recognized text in a scrollable container with monospace-style font, "Copy Text" icon button in section header
  - Acceptance: Section shows extracted text; tapping copy copies to clipboard with confirmation snackbar
- [ ] Implement clipboard copy using `Clipboard.setData()` with success snackbar "Text copied to clipboard"
  - Acceptance: Pasting after copy produces the extracted text

### Verification
- [ ] Document result screen shows extracted text section
- [ ] Text is readable and scrollable for long documents
- [ ] Copy to clipboard works end-to-end

---

## M10: Real-time Camera Overlay (Bonus Feature 2)

**Objective:** Show live face detection bounding boxes on the camera preview.
**Dependencies:** M4 (camera screen), M6 (face detection logic)
**Estimated Complexity:** High

### Tasks

- [ ] Create `lib/features/capture/data/services/realtime_detection_service.dart` that processes camera frames through ML Kit face detector at reduced frequency (every 3rd frame or 500ms throttle) to avoid overwhelming the device
  - Acceptance: Service processes camera stream frames and returns face bounding boxes
- [ ] Create `lib/features/capture/presentation/widgets/detection_overlay.dart` -- CustomPainter that draws semi-transparent primary-colored rounded rectangles over detected face bounding boxes, scaled to match camera preview coordinates
  - Acceptance: Bounding boxes align with faces in the preview
- [ ] Integrate overlay into camera screen: overlay sits on top of `CameraPreview`, updates reactively via `Obx` as detection results change; overlay fades in/out smoothly
  - Acceptance: Live bounding boxes appear around faces during camera preview
- [ ] Handle coordinate mapping between camera resolution and screen display size (accounting for camera aspect ratio vs screen aspect ratio, and front camera mirroring)
  - Acceptance: Boxes are accurately positioned regardless of camera orientation or front/back camera

### Verification
- [ ] Face bounding boxes appear in real-time on camera preview
- [ ] Boxes track correctly when faces move
- [ ] No significant frame drops during detection (target: 15+ fps preview)
- [ ] Works correctly with both front and back cameras

---

## M11: Polish & UX

**Objective:** Ensure all screens have proper loading, empty, and error states; add transitions and micro-interactions.
**Dependencies:** M3-M8 (all feature screens must exist)
**Estimated Complexity:** Medium

### Tasks

#### Loading States
- [ ] Add loading shimmer/skeleton to Home screen while history is loading from Hive
  - Acceptance: Brief skeleton state visible on cold start before items appear
- [ ] Add loading overlay to camera screen while camera is initializing
  - Acceptance: Camera screen shows loading indicator until preview is ready

#### Transitions
- [ ] Add hero animation for thumbnail from history tile to detail screen
  - Acceptance: Thumbnail smoothly animates into full detail view
- [ ] Add fade transition for processing screen step label changes
  - Acceptance: Step text fades between states rather than jumping
- [ ] Add smooth slide animation for bottom sheet modal (capture and delete confirmation)
  - Acceptance: Sheets slide up with spring curve

#### Micro-interactions
- [ ] Add haptic feedback on shutter button press, FAB tap, and delete confirmation
  - Acceptance: Device vibrates briefly on these interactions
- [ ] Add scale animation on FAB press (slight shrink on tap down, bounce back on release)
  - Acceptance: FAB has tactile press animation

#### Edge Cases
- [ ] Handle back button / swipe-back during processing: show "Cancel processing?" confirmation dialog
  - Acceptance: Back gesture during processing shows confirmation before abandoning
- [ ] Handle app backgrounding during camera preview: pause/resume camera lifecycle
  - Acceptance: Camera resumes correctly after app returns to foreground
- [ ] Handle corrupt or unreadable image files: show error state with "Pick Another Image" option
  - Acceptance: Corrupt image triggers error state instead of crash

### Verification
- [ ] All screens have appropriate loading states
- [ ] Transitions feel smooth and intentional
- [ ] Edge cases handled without crashes

---

## M12: Performance & Stability

**Objective:** Ensure all heavy operations run off the main thread, memory is managed properly, and images are compressed appropriately.
**Dependencies:** M6, M7 (processing pipelines must exist to optimize)
**Estimated Complexity:** Medium

### Tasks

- [ ] Audit all ML Kit and image processing calls to verify they use `compute()` or `Isolate.run()` -- fix any that run on main isolate
  - Acceptance: Zero jank frames during processing (verified by Flutter performance overlay)
- [ ] Implement image compression before ML Kit processing: resize input images to max 1920px on longest side to reduce memory usage and processing time
  - Acceptance: Large camera photos are downsized before processing; original preserved for output
- [ ] Implement proper `InputImage` creation from file path with correct rotation metadata for ML Kit
  - Acceptance: ML Kit receives correctly oriented images regardless of camera rotation
- [ ] Add memory cleanup in processing controller `onClose()`: dispose ML Kit detectors, clear cached images
  - Acceptance: No memory leak when navigating away from processing screen repeatedly
- [ ] Verify GetX controller disposal: ensure all controllers call `super.onClose()`, camera controller stops camera, processing controller cancels ongoing work
  - Acceptance: No "controller already disposed" errors during navigation
- [ ] Add image cache management: limit in-memory image cache size, clear cache on low memory warning
  - Acceptance: App does not crash from OOM on devices with 2GB RAM

### Verification
- [ ] Flutter performance overlay shows no red frames during processing
- [ ] Memory usage stays stable through repeated process/view/delete cycles
- [ ] App handles large images (4000+ px) without crashing
- [ ] All GetX controllers disposed without errors

---

## M13: Testing (Minimum Viable)

**Objective:** Add unit tests for critical domain/data logic and widget tests for key screen states.
**Dependencies:** All feature milestones (M3-M8)
**Estimated Complexity:** Medium

### Tasks

#### Unit Tests
- [ ] Test `HistoryRepositoryImpl`: CRUD operations with mock Hive box -- verify save, getAll (sorted by date), getById, delete
  - Acceptance: 4+ tests pass covering CRUD operations
- [ ] Test `HistoryItemMapper`: round-trip entity-to-model-to-entity preserves all fields
  - Acceptance: Mapper test passes
- [ ] Test `ContentDetector`: returns `face` when faces detected, `document` when text detected, handles the priority logic when both are present
  - Acceptance: 3 tests pass covering face-only, document-only, both-detected scenarios
- [ ] Test `FaceProcessingService.process()` with mocked ML Kit: verify correct pipeline step sequence and output paths
  - Acceptance: Test verifies pipeline steps execute in order and result contains expected paths
- [ ] Test `DocumentProcessingService.process()` with mocked ML Kit: verify pipeline produces PDF path
  - Acceptance: Test verifies PDF generation step completes and path is set
- [ ] Test `FileStorageService`: verify files saved to correct directories, deleteFiles removes them
  - Acceptance: File operations verified with temporary directory

#### Widget Tests
- [ ] Test Home screen empty state: verify "No images yet" text and "Get Started" button rendered when repository returns empty list
  - Acceptance: Widget test finds expected text widgets
- [ ] Test Home screen with items: verify correct number of history tiles rendered
  - Acceptance: Widget test finds expected tile count
- [ ] Test Processing screen error states: verify all three error states (generic, no faces, no text) render correct titles and buttons
  - Acceptance: 3 widget tests pass, each verifying state title and action buttons

### Verification
- [ ] `flutter test` passes with all tests green
- [ ] Coverage includes: repository layer, mapper, content detection, processing orchestration, key screen states

---

## M14: Submission Pack

**Objective:** Prepare all submission deliverables: README, demo recording checklist, and build verification.
**Dependencies:** All previous milestones
**Estimated Complexity:** Low

### Tasks

- [ ] Create `README.md` in project root with sections:
  - Project overview and screenshots
  - Architecture overview (clean architecture diagram, layer descriptions)
  - Tech stack and dependencies table
  - Setup instructions (prerequisites, clone, flutter pub get, build_runner, run)
  - Project structure tree
  - Key design decisions and trade-offs
  - Bonus features implemented and rationale
  - Known limitations
  - Acceptance: README is comprehensive enough for a reviewer to set up and understand the project in 5 minutes
- [ ] Verify clean build: `flutter clean && flutter pub get && flutter build ios --no-codesign` and `flutter build apk --debug` both succeed without errors
  - Acceptance: Both builds complete successfully
- [ ] Create demo recording checklist (`docs/DEMO_CHECKLIST.md`):
  - [ ] Show Home screen (empty state)
  - [ ] Open capture modal, select Camera
  - [ ] Camera screen with flash toggle and flip
  - [ ] Capture a face photo
  - [ ] Processing screen with progress
  - [ ] Face Result with before/after slider interaction
  - [ ] Full-screen preview with pinch-to-zoom and B&W toggle
  - [ ] Tap Done, verify item appears in Home
  - [ ] Open capture modal, select Gallery
  - [ ] Pick a document image
  - [ ] Processing auto-detects as document
  - [ ] Document Result with PDF info and Open PDF
  - [ ] Show extracted text (bonus)
  - [ ] Real-time camera overlay with face boxes (bonus)
  - [ ] Swipe-to-delete a history item
  - [ ] Delete confirmation and snackbar
  - [ ] Kill app and relaunch to show persistence
  - [ ] Show an error state (e.g., image with no faces)
  - Acceptance: Checklist covers all required features and bonus features
- [ ] Run `flutter analyze` and fix all warnings/errors
  - Acceptance: Zero analysis issues

### Verification
- [ ] README is present and complete
- [ ] App builds for iOS and Android without errors
- [ ] Demo checklist covers all required and bonus features
- [ ] `flutter analyze` reports zero issues

---

## Global Definition of Done

- [ ] All required screens exist and match Figma v6 states (normal, loading, empty, error)
- [ ] History persists across app restarts (verified by kill + relaunch)
- [ ] Face flow: image -> detection -> annotated result -> saved to history
- [ ] Document flow: image -> text recognition -> PDF generated -> saved to history
- [ ] Result screens show before/after slider (face) or PDF badge + metadata (document)
- [ ] History detail can open generated PDF via external viewer
- [ ] All errors handled gracefully with recovery actions (retry, go back, try another)
- [ ] No image processing or ML work runs on main isolate
- [ ] GetX controllers properly disposed, no memory leaks on navigation
- [ ] README.md with setup instructions, architecture overview, and demo steps
- [ ] Demo recording checklist completed
- [ ] OCR text extraction displayed on document results (bonus)
- [ ] Real-time camera face detection overlay (bonus)

---

## Dependency Graph

```
M1 (Design System)
 |
 v
M2 (Architecture & Core)
 |
 +---> M3 (History / Home / Detail)
 |      |
 |      +---> M4 (Capture / Camera / Gallery)
 |             |
 |             +---> M5 (Processing Orchestrator)
 |                    |
 |                    +---> M6 (Face Flow) --------+
 |                    |                             |
 |                    +---> M7 (Document Flow) -----+
 |                                                  |
 |                                                  v
 |                                           M8 (Result Screens)
 |                                             |         |
 |                                             v         v
 |                                     M9 (OCR Bonus) M10 (Camera Overlay Bonus)
 |
 +---> M11 (Polish) -- requires M3-M8
 +---> M12 (Performance) -- requires M6, M7
 +---> M13 (Testing) -- requires M3-M8
 +---> M14 (Submission) -- requires all
```

---

## Appendix: Figma Screen Inventory

| Screen | V6 Label | Milestone | States |
|--------|----------|-----------|--------|
| Home | 1. Home | M3 | Normal, Empty |
| Capture Modal | 2. Capture Modal | M4 | Normal |
| Camera | 3. Camera | M4 | Normal, No Permission |
| Processing | 4. Processing | M5 | In Progress, Error, No Faces, No Text |
| Face Result | 5a. Face Result | M8 | Normal (new), Normal (from history) |
| Document Result | 5b. Document Result | M8 | Normal (new), Normal (from history) |
| Full-Screen Preview | Preview - Original/B&W/Zoomed | M8 | Original, B&W On, Zoomed |
| Delete Confirmation | Delete Confirmation | M3 | Sheet overlay |
| Home (item deleted) | Home (item deleted) | M3 | Snackbar shown |
| Swipe Delete | Swipe Delete | M3 | Swiped state |
