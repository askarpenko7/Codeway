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
- share_plus: ^10.1.4 (use `ShareHelper.shareFile(path)` -- see Utilities below)
- intl: ^0.19.0 (date formatting via `DateFormatter` utility)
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
- `FilePaths`: `lib/core/utils/file_paths.dart` (abstract class)
  - `init()` must be called in main.dart before anything else (caches docs dir)
  - `toRelative(abs)` / `toAbsolute(rel)` for iOS sandbox UUID rotation safety
  - All dirs under `imageflow/` subdirectory of app documents
  - Four getters: `originalsDir`, `processedDir`, `thumbnailsDir`, `pdfsDir`
  - Lazy creation: each getter creates directory on first access if it doesn't exist
- `FileStorageService`: `lib/core/services/file_storage_service.dart` (concrete class, not abstract)
  - Uses `Uuid().v4()` for unique filenames in `saveOriginal`
  - `saveOriginal` copies file preserving extension; other save methods write Uint8List bytes
  - `deleteFiles` silently skips non-existent paths
- `HistoryItemMapper` converts abs<->relative paths at persistence boundary (see bugfixes.md)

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
- `main.dart`: `FilePaths.init()` first, then Hive adapters registered AFTER `Hive.initFlutter()`, box opened and put into GetX DI via `Get.put`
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
  - `shareItem()` uses `ShareHelper.shareFile` (face: output/input image; document: PDF)
  - `saveToGallery()` uses `Gal.putImage` (face: output image; document: input image)
  - `openPdf()` uses `OpenFilex.open` on item.pdfPath
- `HistoryDetailBinding`: `lib/features/history/presentation/bindings/history_detail_binding.dart`
  - Same pattern as HomeBinding
- `HistoryDetailScreen`: `lib/features/history/presentation/screens/history_detail_screen.dart`
  - `GetView<HistoryDetailController>`, uses `Obx` for reactive item
  - Face layout: AppTopBar "Face Result" + back, date caption (DateFormatter.dateAndTime), BeforeAfterSlider with expand, action bar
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

## EXIF Orientation / ML Kit Bug
- See `bugfixes.md` for full details on EXIF fix and iOS sandbox UUID rotation fix
- `ImageOrientation` utility: `getApplicationCacheDirectory()/normalized/` for temp normalized files
- Processing services copy to persistent docs dir via `saveOriginal(normalizedPath)`

## Completed Milestones
- M1-M8 ALL COMPLETE (all tasks and verification checkboxes done)

## Before/After Slider Widget (M8)
- `BeforeAfterSlider`: `lib/design_system/widgets/before_after_slider.dart`
  - StatefulWidget (tracks slider position internally, not via GetX -- acceptable for local drag state)
  - Params: `beforeImagePath`, `afterImagePath`, `onExpandTap` (VoidCallback?), `initialPosition` (default 0.55)
  - Layout: AspectRatio(3/4) > ClipRRect(md) > Container(surface) > LayoutBuilder > GestureDetector > Stack
  - Stack layers: before image (full), after image (ClipRect with _LeftClipClipper), divider line (3px white), handle (36px), expand button
  - _LeftClipClipper: clips to Rect.fromLTRB(0, 0, sliderX, height) -- "after" visible on left
  - Handle: white circle, AppShadows.handle, CustomPaint with _ChevronPainter (left/right chevrons, stroke #1A1A24)
  - Expand button: ClipOval > BackdropFilter(blur 8) > Container(rgba(0,0,0,0.5)), CustomPaint with _ExpandIconPainter
  - Dart 3.11 wildcard `_` used for errorBuilder unused params: `(_, _, _)`

## Face Result Screen (M8)
- `FaceResultController`: `lib/features/face_flow/presentation/controllers/face_result_controller.dart`
  - Constructor takes `HistoryRepository` + `FileStorageService`
  - `Rx<ProcessingResult?> result`, `RxBool isSaved`, `Rx<DateTime> createdAt`
  - `_loadFromArguments()`: accepts `ProcessingResult` (new, isSaved=false) or `HistoryItem` (from history, isSaved=true)
  - `saveToHistory()`: creates HistoryItem with Uuid, saves via repo, navigates to home with `Get.offAllNamed`
  - `shareItem()`: `ShareHelper.shareFile(current.outputPath)`
  - `saveToGallery()`: `Gal.putImage(outputPath)`, returns bool
  - `deleteItem()`: deletes from repo (if saved) + disk files, returns bool
- `FaceResultBinding`: `lib/features/face_flow/presentation/bindings/face_result_binding.dart`
  - Same pattern as HistoryDetailBinding
- `FaceResultScreen`: `lib/features/face_flow/presentation/screens/face_result_screen.dart`
  - `GetView<FaceResultController>`, `Obx` for reactive result
  - Layout: AppTopBar "Face Result" + back, date caption (hidden for new captures, shown for history), BeforeAfterSlider, ActionBar, conditional Done button
  - Done button: only shown when `!isSaved`, calls `saveToHistory()`
  - Expand button: navigates to fullScreenPreview with `{inputPath, outputPath}` map arguments
  - Delete: confirmation bottom sheet, `Get.offAllNamed(AppRoutes.home)` + post-frame snackbar
  - Not-found state: AppStateIcon.error + "Result not found" + "Go Back" button
- ProcessingController passes `ProcessingResult` as route arguments via `Get.offNamed`

## Full-Screen Face Preview (M8)
- `PreviewController`: `lib/features/face_flow/presentation/controllers/preview_controller.dart`
  - No DI deps -- reads `Get.arguments` map with `inputPath`/`outputPath`/`hideToggle` keys
  - `RxBool isBwEnabled`, `RxDouble zoomScale`, `RxBool isZooming`, `late final bool hideToggle`
  - `toggleBw()`, `currentImagePath` getter (returns outputPath when hideToggle), `shareImage()`, `saveToGallery()`
- `PreviewBinding`: `lib/features/face_flow/presentation/bindings/preview_binding.dart`
  - Simple `Get.lazyPut<PreviewController>`
- `FullScreenPreviewScreen`: `lib/features/face_flow/presentation/screens/full_screen_preview.dart`
  - Background: #0A0A10, InteractiveViewer with TransformationController
  - `_ZoomableImage` StatefulWidget (owns TransformationController, reports scale to controller)
  - Top overlay: back + share + save icon buttons, previewTopOverlay gradient
  - Bottom overlay: "B&W Filter" label + custom _BwToggle, previewBottomOverlay gradient; hidden when hideToggle=true
  - _BwToggle: 48x28 track, 22px knob, AnimatedContainer + AnimatedPositioned
  - Zoom indicator pill: shown when isZooming, displays "N.Nx" text
  - Overlays fade to 0.3 opacity when zoomed

## Shared Utilities (post-M8)
- `DateFormatter`: `lib/core/utils/date_formatter.dart` (abstract class)
  - `dateOnly(DateTime)` -> "20 Feb, 2026", `dateAndTime(DateTime)` -> "20 Feb, 2026 2:22 PM"
- `ShareHelper`: `lib/core/utils/share_helper.dart` (abstract class)
  - `shareFile(path)` / `shareFiles(paths)` -> wraps `Share.shareXFiles`
  - Uses `MediaQuery.sizeOf` for centered 1x1 Rect origin (NOT findRenderObject -- that was slow)
- Share loading pattern: controllers have `RxBool isSharing`, screens show `_SharingOverlay` widget (see bugfixes.md)

## Bug Fix Patterns (important for future reference)
- GetX Obx: NEVER wrap in Obx if no `.obs`/`.value` is read inside the builder. Use conditional wrapping when path depends on a non-reactive flag (e.g., `hideToggle ? staticWidget : Obx(() => reactiveWidget)`)
- PreviewController.hideToggle/inputPath/outputPath: plain fields (not `late final`) + `hasError` RxBool for missing files
- HistoryDetailScreen._navigateToPreview: guards with `File.existsSync()` before navigation
- FullScreenPreviewScreen: has `_ErrorState` widget for missing image files

## Document Flow (M7) Details
- See `m7-document-flow.md` for service details
