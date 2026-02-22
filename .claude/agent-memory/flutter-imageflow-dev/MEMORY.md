## Project structure
- Flutter app lives in `application/` (root has docs + README).
- Feature-first layout under `application/lib/`: `features/capture`, `features/processing`, `features/face_flow`, `features/document_flow`, `features/history`.
- Shared modules: `application/lib/core` and `application/lib/design_system`.

## Notable implementation details
- Document perspective correction is intentionally simplified to an axis-aligned crop in `features/document_flow/data/services/perspective_transform_service.dart` with isolate offloading.
# ImageFlow Project Memory

## Project Structure
- Root: `/Users/alexanderkarpenko/Developer/Codeway`, Flutter app: `application/`
- Docs: `docs/DEV_PLAN.md`, `docs/flutter-case.md`, `docs/figma-mockups/v6-screens.html`
- Design system: `lib/design_system/{tokens,widgets}/`
- Features: `lib/features/{feature_name}/{data,domain,presentation}/`

## Architecture & Conventions
- Clean Architecture (domain/data/presentation) + GetX (no setState ever)
- `abstract final class` for utility/token classes; `abstract class` for interfaces meant to be implemented
- Controllers: `{Feature}Controller extends GetxController`, reactive state with `.obs` / `Obx()`
- Bindings: `{Feature}Binding extends Bindings`, `Get.lazyPut` with `fenix: true` for recreatable controllers
- Hive for persistence, hand-coded adapters (no build_runner)
- Dart 3.11: `?element` null-aware list syntax, wildcard `_` for unused params

## Key Dependencies
- get: ^4.7.2, hive: ^2.2.3, camera: ^0.11.1, image_picker: ^1.1.2
- google_mlkit_face_detection: ^0.12.0, google_mlkit_text_recognition: ^0.14.0
- permission_handler: ^11.3.1, share_plus: ^10.1.4, gal: ^2.3.0, open_filex: ^4.5.0

## Data Layer (History Feature)
- `HistoryItem` entity with const constructor + copyWith
- `HistoryItemModel` + adapters (typeId=0, typeId=1) in `data/models/`
- `HistoryItemMapper` converts entity<->model, abs<->relative paths at persistence boundary
- `HistoryRepositoryImpl` takes `Box<HistoryItemModel>`, keyed by item.id
- `watchAll()` uses broadcast StreamController + per-subscriber wrapper seeded with initial state
- `FilePaths.init()` in main.dart, `toRelative()`/`toAbsolute()` for iOS sandbox safety
- `FileStorageService` for file CRUD, `deleteFiles` silently skips non-existent paths

## DI Setup
- `main.dart`: FilePaths.init() -> Hive init + adapters -> open box -> Get.put(box)
- `InitialBinding`: registers HistoryRepository, FileStorageService, PermissionService
- `HomeBinding`: lazyPut HomeController with fenix: true

## Home Screen
- `HomeController`: items (RxList), isLoading (RxBool), watchAll subscription
- `deleteItem(id)`: optimistic UI -- items.removeWhere FIRST (sync), then repo.delete (async), rollback on failure
- `refreshItems()`: safety net for when returning from detail screen
- `HomeScreen`: GetView, Obx with 3 states (loading/empty/list), FAB, swipe-to-delete

## Routes
- home `/`, camera `/camera`, processing `/processing`, faceResult `/face-result`
- documentResult `/document-result`, historyDetail `/history-detail`, fullScreenPreview `/full-screen-preview`, textViewer `/text-viewer`

## Critical Bug Fix Patterns (see bugfixes.md for details)
- Bottom sheet pop: ALWAYS use `Navigator.of(context, rootNavigator: true).pop()` with GetMaterialApp
- Delete order: optimistic UI update FIRST (sync removeWhere), then persist to Hive, rollback if Hive fails
- Dismissible.onDismissed is VoidCallback (fire-and-forget) -- reactive list MUST update synchronously to avoid blank-state flash
- watchAll() pattern: broadcast StreamController + box.watch() setup on first listener, teardown on last cancel
- iOS paths: store relative in Hive, resolve to absolute at runtime (UUID rotation)
- iOS camera lifecycle: treat `inactive` as transient (debounce/cancel), dispose on `hidden/paused/detached`, and always gate resume re-init by route visibility (`_pausedByRoute`)

## Camera (M4 + M10)
- `AppCameraController` (avoids name conflict with camera package)
- `RealtimeDetectionService` for live face detection overlay
- `DetectionOverlay` CustomPainter, coordinate mapping in CameraScreen

## Result Screens
- Face: BeforeAfterSlider, full-screen preview with pinch-to-zoom + B&W toggle
- Document: PDF badge, text viewer, Open PDF button
- Both: share (ShareHelper), save to gallery (Gal), delete confirmation

## Utilities
- `DateFormatter`: dateOnly, dateAndTime
- `ShareHelper`: shareFile/shareFiles (centered origin rect)
- `ImageOrientation`: normalize EXIF before ML Kit processing

## Testing (M13)
- Dev dependency: `mocktail: ^1.0.4` for mocking
- `FilePaths.setTestRootPath()` -- @visibleForTesting method added for unit tests
- Mock path_provider in tests: `setMockMethodCallHandler` on both `plugins.flutter.io/path_provider` AND `plugins.flutter.io/path_provider_macos`
- GetX widget tests: register controller with `Get.put()` before `pumpWidget`, use `GetMaterialApp(home: ...)`, call `Get.reset()` in tearDown
- ProcessingController `imagePath` is `late final` -- set by `onInit` from `Get.arguments`. For widget tests, let `onInit` run with null arguments (sets `imagePath = ''`, triggers generic error state), then override `errorType.value` before pump
- Hive `Box.values` getter: use `when(() => mockBox.values).thenReturn(...)` directly (no argument matchers)
- Must `registerFallbackValue` for `HistoryItemModel` before using `any()` with `Box.put`
- 30 tests total (8 test files), all green

## Completed Milestones
- M1-M8, M10, M11, M12, M13 ALL COMPLETE

## Detailed References
- `bugfixes.md` -- all bug fix patterns and root causes
- `m7-document-flow.md` -- document processing service details
- `testing.md` -- testing patterns and gotchas
