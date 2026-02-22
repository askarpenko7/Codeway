# Testing Patterns & Gotchas

## Test File Locations
- `test/features/history/data/repositories/history_repository_impl_test.dart` (6 tests)
- `test/features/history/data/mappers/history_item_mapper_test.dart` (3 tests)
- `test/features/processing/data/services/content_detector_test.dart` (4 tests)
- `test/features/face_flow/data/services/face_processing_service_test.dart` (2 tests)
- `test/features/document_flow/data/services/document_processing_service_test.dart` (2 tests)
- `test/core/services/file_storage_service_test.dart` (5 tests)
- `test/features/history/presentation/screens/home_screen_test.dart` (4 tests)
- `test/features/processing/presentation/screens/processing_screen_test.dart` (3 tests)
- `test/features/history/presentation/controllers/home_controller_test.dart` (1 test, pre-existing)

## Key Gotchas

### FilePaths in tests
- `FilePaths.init()` calls `getApplicationDocumentsDirectory()` which requires platform bindings
- Added `@visibleForTesting static void setTestRootPath(String rootPath)` to bypass
- Call in setUp: `FilePaths.setTestRootPath('/fake/docs/imageflow')`

### path_provider mocking for services that use Isolate + ImageOrientation
- Must mock BOTH `plugins.flutter.io/path_provider` AND `plugins.flutter.io/path_provider_macos`
- ImageOrientation.normalize uses `getApplicationCacheDirectory()` which goes through path_provider
- Return tempDir.path for all method calls

### Hive Box mocking with mocktail
- `Box.values` is a getter (Iterable) -- use `when(() => mockBox.values).thenReturn([...])` directly
- `Box.put(key, value)` requires `registerFallbackValue` for the value type
- `Box.get(key)` and `Box.delete(key)` work straightforwardly with `any()`

### GetX widget test infrastructure
- Create controller manually with mocked deps, register via `Get.put<T>()`
- Wrap screen in `GetMaterialApp(home: const MyScreen())` -- NOT `MaterialApp`
- Call `Get.reset()` in every `tearDown` to clean GetX DI container
- `Get.testMode = true` prevents some lifecycle auto-calls

### ProcessingController widget tests
- `ProcessingController.imagePath` is `late final`, set in `onInit` from `Get.arguments`
- When `Get.put` is called, it triggers `onInit`, which sets `imagePath = ''` (null args)
- onInit then calls `_setError(type: 'generic')` because path is empty
- Override `controller.errorType.value` AFTER `Get.put` to test different error states
- DO NOT try to set `imagePath` before Get.put -- `late final` only allows one assignment

### FaceProcessingService / DocumentProcessingService tests
- These use Isolate.run() for real image processing -- need a real JPEG file
- Create minimal test images with `img.Image(width: 100, height: 100)` + `img.encodeJpg()`
- Mock DetectFacesUseCase / RecognizeTextUseCase at the use case level
- Mock FileStorageService to return fake paths
- Verify pipeline steps via onProgress callback, verify file storage calls via mocktail verify()
