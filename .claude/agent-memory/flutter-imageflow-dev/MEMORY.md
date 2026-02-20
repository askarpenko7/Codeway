# ImageFlow Project Memory

## Project Structure
- Project root: `/Users/alexanderkarpenko/Developer/Codeway`
- Flutter app: `application/` (package name: `application`)
- Docs + plan: `docs/DEV_PLAN.md`, `docs/flutter-case.md`
- Figma mocks: `docs/figma-mockups/v6-screens.html` (source of truth for UI)
- Design tokens CSS: `docs/figma-mockups/styles.css`

## Architecture
- Clean Architecture: domain / data / presentation per feature
- Feature-first under `lib/features/{feature_name}/{data,domain,presentation}/`
- Design system under `lib/design_system/tokens/` and `lib/design_system/widgets/`
- GetX for state management, routing, and DI
- Hive for local storage (initialized in main.dart)
- Abstract classes use `abstract final class` pattern (not `abstract class` alone)

## Naming Conventions
- Token classes: `AppColors`, `AppSpacing`, `AppRadii`, `AppTypography`, `AppGradients`, `AppShadows`
- Use `abstract final class` for utility/token classes (no instantiation)
- Routes class: `AppRoutes` (abstract)
- Theme class: `AppTheme` (abstract)
- Controllers: `{Feature}Controller extends GetxController`

## Key Dependencies (pubspec.yaml)
- SDK: ^3.11.0
- get: ^4.7.2, hive: ^2.2.3, hive_flutter: ^1.1.0
- camera: ^0.11.1, image_picker: ^1.1.2, image: ^4.5.3
- google_mlkit_face_detection: ^0.12.0, google_mlkit_text_recognition: ^0.14.0
- pdf: ^3.11.2, path_provider: ^2.1.5, uuid: ^4.5.1
- permission_handler: ^11.3.1 (resolved to 11.4.0)
- share_plus: ^10.1.4 (API: `Share.shareXFiles([XFile(path)])`, NOT SharePlus.instance)
- open_filex: ^4.5.0 (API: `OpenFilex.open(path)`)
- gal: ^2.3.0 (API: `Gal.putImage(path)` for images, `Gal.putVideo` for videos)

## Design Token Values (from v6 Figma)
- Background: #1A1A24, Surface: #232432, SurfaceContainer: #28283B
- Primary: #EC6470, PrimaryDark: #EB546D, PrimaryLight: #EC6971
- TextPrimary: #FFFFFF, TextSecondary: #6B6A75
- Divider: #353543, Error: #CF6679
- Font: SF Pro Display (.SF Pro Display on Apple)
- Radii: xs=8, sm=12, md=16, lg=20, xl=28, full=999
- FAB shadow: 0 6px 20px rgba(236,100,112,0.4)

## Widget Patterns
- Widgets under `lib/design_system/widgets/` use `StatelessWidget` with `const` constructors
- Buttons use `GestureDetector` (not Material buttons) for full custom styling
- `showAppBottomSheet()` is a top-level function (not a widget)
- `showAppSnackbar()` is a top-level function using `ScaffoldMessenger`
- `AppStateIcon` has named constructors: `.muted()` and `.error()`
- `AppActionBar` uses `ActionBarItem` data class for items
- `AppHistoryTile` wraps content in `Dismissible` when `onDismissed` is provided
- Dart 3.11: use `?element` null-aware syntax in list literals (linter: `use_null_aware_elements`)
- Barrel exports: `tokens/tokens.dart` and `widgets/widgets.dart` with `library;` directive

## Data Model (M2)
- `ProcessingType` enum: `lib/features/history/domain/enums/processing_type.dart` (face, document)
- `HistoryItem` entity: `lib/features/history/domain/entities/history_item.dart` (const constructor, copyWith)
- `HistoryItemModel` + hand-coded adapters: `lib/features/history/data/models/history_item_model.dart`
  - `HistoryItemModelAdapter` typeId=0, `ProcessingTypeAdapter` typeId=1
  - DateTime stored as `millisecondsSinceEpoch` (int), metadata stored as JSON string
  - No build_runner needed -- all adapters are hand-coded
- `HistoryItemMapper`: `lib/features/history/data/mappers/history_item_mapper.dart` (abstract final class, static methods)
- `StorageService` (pre-existing): `lib/core/services/storage_service.dart` uses `Box<Map>` -- will need updating when repository is implemented to use `Box<HistoryItemModel>`

## Repository Pattern (M2)
- `HistoryRepository` (abstract): `lib/features/history/domain/repositories/history_repository.dart`
  - Uses `abstract class` (not `abstract final class`) because it is meant to be implemented
  - 5 methods: getAll, getById, save, delete, watchAll
- `HistoryRepositoryImpl`: `lib/features/history/data/repositories/history_repository_impl.dart`
  - Takes `Box<HistoryItemModel>` in constructor (box must be opened + adapters registered before)
  - Uses item.id as Hive key (put/get/delete by string key)
  - `getAll()` sorts by createdAt descending (newest first)
  - `watchAll()` uses StreamController seeded with current state + box.watch() for changes
  - No dependency on StorageService -- takes box directly

## File Storage (M2)
- `FilePaths`: `lib/core/utils/file_paths.dart` (abstract class, not abstract final -- pre-existing pattern)
  - All dirs under `imageflow/` subdirectory of app documents
  - Four getters: `originalsDir`, `processedDir`, `thumbnailsDir`, `pdfsDir`
  - Private `_appRoot` getter for the `imageflow/` parent directory
  - Lazy creation: each getter creates directory on first access if it doesn't exist
  - Old getters (`processedImagesDir`, `pdfDir`) were replaced; no other files referenced them
- `FileStorageService`: `lib/core/services/file_storage_service.dart` (concrete class, not abstract)
  - Uses `Uuid().v4()` for unique filenames in `saveOriginal`
  - `saveOriginal` copies file preserving extension; other save methods write Uint8List bytes
  - `deleteFiles` silently skips non-existent paths

## Permissions (M2)
- `PermissionService`: `lib/core/services/permission_service.dart` (concrete class)
  - Uses `permission_handler` package imported with `as permission_handler` prefix to avoid name collision on `openAppSettings`
  - `requestCamera()` / `requestPhotos()` return `true` for granted or limited status
  - `openAppSettings()` delegates to package-level `openAppSettings()`
  - iOS Podfile has `PERMISSION_CAMERA=1` and `PERMISSION_PHOTOS=1` GCC macros in post_install
  - iOS Info.plist already had NSCameraUsageDescription and NSPhotoLibraryUsageDescription
  - Android manifest already had CAMERA and READ_MEDIA_IMAGES permissions

## DI & Routing (M2)
- `InitialBinding`: `lib/core/bindings/initial_binding.dart` extends `Bindings`
  - Registers `HistoryRepository` -> `HistoryRepositoryImpl` (lazy singleton)
  - Registers `FileStorageService` (lazy singleton)
  - Registers `PermissionService` (lazy singleton)
  - Expects `Box<HistoryItemModel>` already in GetX DI (registered in main.dart)
- `main.dart`: Hive adapters registered AFTER `Hive.initFlutter()`, box opened and put into GetX DI via `Get.put`
  - Box name constant: `kHistoryBoxName = 'history'`
  - Registration order: ProcessingTypeAdapter first, then HistoryItemModelAdapter
- `app.dart`: `initialBinding: InitialBinding()` on `GetMaterialApp`
- Route constants in `AppRoutes`: home `/`, camera `/camera`, processing `/processing`, faceResult `/face-result`, documentResult `/document-result`, historyDetail `/history-detail`, fullScreenPreview `/full-screen-preview`
  - Capture modal is NOT a route (shown as bottom sheet from home)
  - Old routes `/capture` and `/result` removed
  - Home route now uses real `HomeScreen` + `HomeBinding` (no longer placeholder)

## Home Screen (M3)
- `HomeController`: `lib/features/history/presentation/controllers/home_controller.dart`
  - Constructor takes `HistoryRepository` + `FileStorageService` (injected via binding)
  - `RxList<HistoryItem> items`, `RxBool isLoading`
  - `onInit()` subscribes to `repository.watchAll()`, cancels subscription in `onClose()`
  - `deleteItem(id)` collects all file paths from item, deletes from repo then disk
  - Uses `?element` null-aware list syntax for optional paths
- `HomeBinding`: `lib/features/history/presentation/bindings/home_binding.dart`
  - `Get.lazyPut<HomeController>` with `Get.find` for repo and file storage service
- `HomeScreen`: `lib/features/history/presentation/screens/home_screen.dart`
  - Extends `GetView<HomeController>` (not StatelessWidget directly)
  - Layout: Scaffold > SafeArea > Stack (Column[AppTopBar, Expanded(Obx)] + Positioned FAB)
  - Three states: loading (CircularProgressIndicator), empty (_EmptyState), list (_HistoryList)
  - `_EmptyState`: AppStateIcon.muted + "No images yet" + description + "Get Started" button
  - `_HistoryList`: ListView.separated with AppHistoryTile, gap 10px, bottom padding 100 for FAB
  - Swipe-to-delete: uses `onDismissed` on AppHistoryTile (already has Dismissible built in)
  - Delete confirmation: `showAppBottomSheet` with title, description, danger button, cancel
  - Date formatting: static `_formatDate` method ("Jan 14, 2026" format)
  - Capture modal: placeholder bottom sheet with "Choose Source" title (to be implemented in capture feature)

## History Detail Screen (M3)
- `HistoryDetailController`: `lib/features/history/presentation/controllers/history_detail_controller.dart`
  - Constructor takes `HistoryRepository` + `FileStorageService`
  - `Rx<HistoryItem?> item`, `RxBool isLoading`
  - `onInit()` reads `Get.arguments` as String? ID, loads via `repository.getById(id)`
  - `deleteItem()` returns bool, collects file paths, deletes from repo + disk
  - `shareItem()` uses `Share.shareXFiles` (face: output/input image; document: PDF)
  - `saveToGallery()` uses `Gal.putImage` (face: output image; document: input image)
  - `openPdf()` uses `OpenFilex.open` on item.pdfPath
- `HistoryDetailBinding`: `lib/features/history/presentation/bindings/history_detail_binding.dart`
  - Same pattern as HomeBinding
- `HistoryDetailScreen`: `lib/features/history/presentation/screens/history_detail_screen.dart`
  - `GetView<HistoryDetailController>`, uses `Obx` for reactive item
  - Face layout: AppTopBar "Face Result" + back, date caption, image container (ClipRRect+Image.file), action bar
  - Document layout: AppTopBar "PDF Created" + back, centered with Spacers, AppPdfBadge, title (pageTitle), metadata (middot-separated), action bar, "Open PDF" AppPrimaryButton
  - Delete: shows confirmation bottom sheet, then `Get.offAllNamed(AppRoutes.home)` + post-frame snackbar
  - Not-found state: AppStateIcon.error + "Item not found" + "Go Back" button
- Navigation: Home screen `_onItemTap` calls `Get.toNamed(AppRoutes.historyDetail, arguments: item.id)`
- Routes: `/history-detail` now uses real `HistoryDetailScreen` + `HistoryDetailBinding`

## Camera Screen (M4)
- `AppCameraController`: `lib/features/capture/presentation/controllers/camera_controller.dart`
  - Named `AppCameraController` to avoid conflict with camera package's `CameraController`
  - Constructor takes `PermissionService` (injected via binding)
  - Reactive: `isInitialized`, `hasPermission`, `isFlashOn`, `isFrontCamera`, `isCapturing` (all RxBool)
  - `onInit()` calls `_checkPermissionAndInit()` -> requests camera -> initializes if granted
  - `_initCamera()` uses `availableCameras()`, picks front/back based on `isFrontCamera`, ResolutionPreset.high, enableAudio: false
  - `toggleFlash()` switches between FlashMode.torch and FlashMode.off
  - `flipCamera()` disposes old camera, reinits with opposite direction, resets flash
  - `takePicture()` returns file path or null, guards against double-tap via `isCapturing`
  - `pickFromGallery()` uses ImagePicker, navigates to processing with image path
  - `openSettings()` delegates to PermissionService.openAppSettings()
  - `onClose()` disposes camera controller
- `CameraBinding`: `lib/features/capture/presentation/bindings/camera_binding.dart`
  - Registers `AppCameraController` with `Get.lazyPut`, finds `PermissionService`
- `CameraScreen`: `lib/features/capture/presentation/screens/camera_screen.dart`
  - `GetView<AppCameraController>`, three states: no-permission, loading, viewfinder
  - Full-screen preview uses ClipRect + OverflowBox to cover without letterboxing
  - Top overlay: back button (left) + flash toggle (right), uses `AppGradients.previewTopOverlay`
  - Bottom overlay: gallery thumbnail (left) + shutter (center) + flip (right), uses `AppGradients.cameraBottomOverlay`
  - Shutter: 72px, white 3px border ring + white filled inner circle, navigates to processing
  - Gallery thumbnail: 48px, surfaceContainer bg, xs radius, 2px white 15% border, placeholder icon
  - Flip: 48px circle, rgba(255,255,255,0.1) bg, cameraswitch_rounded icon
  - No-permission state: back button, centered AppStateIcon.muted (no_photography_outlined), title "Camera Access Required", description, Open Settings + Use Gallery Instead buttons, maxWidth 260
- Routes: `/camera` now uses `CameraScreen` + `CameraBinding` (not placeholder)

## Completed Tasks
- M1 Tokens: All 6 token files created and passing analysis
- M1 Theme: `AppTheme.dark` in `lib/app/theme.dart` using design tokens; `app.dart` references `AppTheme.dark`
- M1 Widgets: All 13 reusable widgets + 2 barrel exports created, `flutter analyze` clean
- M2 Data Model: All 4 files created (enum, entity, model+adapters, mapper), `flutter analyze` clean
- M2 Repository Pattern: Abstract interface + Hive impl created, `flutter analyze` clean
- M2 File Storage: FilePaths expanded + FileStorageService created, `flutter analyze` clean
- M2 DI & Routing: InitialBinding, main.dart Hive setup, app.dart binding, routes.dart all pages, `flutter analyze` clean
- M2 Permissions: PermissionService + permission_handler dep + iOS Podfile macros, `flutter analyze` clean
- M2 COMPLETE: All tasks and verification checkboxes done
- M3 Home Screen: All 5 tasks done (controller, binding, screen, swipe-delete, confirmation sheet), `flutter analyze` clean
- M3 History Detail: All 6 tasks done (controller, binding, screen, Open PDF, Share, Save), `flutter analyze` clean
- M3 COMPLETE: All tasks and verification checkboxes done
- M4 Camera Screen: All 6 tasks done (controller, binding, screen, permission state, shutter, gallery thumbnail), `flutter analyze` clean
- M4 Verification: All 5 checkboxes done
- M4 COMPLETE: All tasks and verification checkboxes done
- M5 Content Detection: All 3 tasks done (ProcessingStep enum, ProcessingResult model, ContentDetector service), `flutter analyze` clean
- M5 Processing Controller: 2 tasks done (ProcessingController + ProcessingBinding), routes.dart wired, `flutter analyze` clean
- M5 Processing Screen UI: All 5 tasks done (screen, cancel, error, no-faces, no-text states), `flutter analyze` clean
- M5 Verification: All 5 checkboxes done
- M5 COMPLETE: All tasks and verification checkboxes done

## Processing Feature (M5)
- `ProcessingStep` enum: `lib/features/processing/domain/models/processing_step.dart`
  - 10 values: detecting, analyzing, cropping, filtering, compositing, edgeDetecting, transforming, enhancing, generatingPdf, saving
  - Each has `label` getter returning human-readable string (e.g. "Detecting content...")
  - Uses Dart 3 switch expression on `this`
- `ProcessingResult` class: `lib/features/processing/domain/models/processing_result.dart`
  - Immutable data class with const constructor
  - Fields: type (ProcessingType), inputPath, outputPath, thumbnailPath?, pdfPath?, metadata (Map)
  - NOT an entity (no id, no copyWith, no equality override) -- it's a transient pipeline output
- `ContentDetector` service: `lib/features/processing/data/services/content_detector.dart`
  - Concrete class (not abstract) -- similar pattern to FileStorageService/PermissionService
  - Constructor accepts optional FaceDetector/TextRecognizer for testing
  - `detect(imagePath)` runs face detection + text recognition concurrently via Future.wait
  - Priority: faces > text > default document
  - `dispose()` closes both ML Kit detectors
  - Uses InputImage.fromFilePath (not fromFile)
- `ProcessingController`: `lib/features/processing/presentation/controllers/processing_controller.dart`
  - Constructor takes `ContentDetector` (injected via binding)
  - Reactive state: currentStep (Rx<ProcessingStep>), progress (RxDouble 0-1), isCancelled, hasError, errorMessage, errorType, detectedType (Rx<ProcessingType?>)
  - `imagePath` from `Get.arguments` (String) in `onInit()`
  - `start()` runs detection, updates progress, navigates to result route on success
  - Error types: "no_faces", "no_text", "generic"
  - `retryAsDocument()` / `retryAsFace()` use `_forcedType` to skip detection
  - `cancel()` sets isCancelled and navigates home with `Get.offAllNamed`
  - `pickAnotherImage()` uses `Get.back()`
  - Disposes ContentDetector in `onClose()`
- `ProcessingBinding`: `lib/features/processing/presentation/bindings/processing_binding.dart`
  - Registers ContentDetector then ProcessingController (both lazyPut)
  - Routes.dart wired: processing route has ProcessingBinding + real ProcessingScreen
- `ProcessingScreen`: `lib/features/processing/presentation/screens/processing_screen.dart`
  - `GetView<ProcessingController>`, uses `Obx` for reactive state switching
  - Four states via switch on errorType: in-progress, error (generic), no_faces, no_text
  - In-progress state: _ImageThumbnail (120x120, surface bg, rounded-md, Image.file), "Processing..." (pageTitle), AppProgressBar (maxWidth 260), step label (caption), Cancel (AppTextButton)
  - Error state: AppStateIcon.error (error_outline_rounded), "Processing Failed" (sheetTitle), description (sheetBody), Retry (primary), Pick Another (secondary), Go Home (text)
  - No-faces state: AppStateIcon.muted (person_off_outlined), "No Faces Detected", Try Another (primary), Scan as Document (secondary), Go Home (text)
  - No-text state: AppStateIcon.muted (content_paste_off_outlined), "No Text Found", Try Another (primary), Process as Face (secondary), Go Home (text)
  - Error state buttons max-width 260, spacing matches Figma exactly (16/6/32/10/12 gaps)
