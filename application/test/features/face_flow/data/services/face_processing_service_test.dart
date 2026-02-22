import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:mocktail/mocktail.dart';

import 'package:application/core/services/file_storage_service.dart';
import 'package:application/features/face_flow/domain/models/detected_face.dart';
import 'package:application/features/face_flow/domain/usecases/detect_faces_usecase.dart';
import 'package:application/features/face_flow/data/services/face_processing_service.dart';
import 'package:application/features/history/domain/enums/processing_type.dart';
import 'package:application/features/processing/domain/models/processing_step.dart';

// ---------------------------------------------------------------------------
// Mocks
// ---------------------------------------------------------------------------

class _MockDetectFacesUseCase extends Mock implements DetectFacesUseCase {}

class _MockFileStorageService extends Mock implements FileStorageService {}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/// Creates a minimal 100x100 JPEG image as bytes for testing.
Uint8List _createTestJpegBytes() {
  final image = img.Image(width: 100, height: 100);
  img.fill(image, color: img.ColorRgba8(128, 128, 128, 255));
  return Uint8List.fromList(img.encodeJpg(image, quality: 80));
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockDetectFacesUseCase mockDetectFaces;
  late _MockFileStorageService mockFileStorage;
  late FaceProcessingService service;
  late Directory tempDir;
  late String testImagePath;

  setUpAll(() {
    registerFallbackValue(Uint8List(0));
  });

  setUp(() async {
    mockDetectFaces = _MockDetectFacesUseCase();
    mockFileStorage = _MockFileStorageService();
    service = FaceProcessingService(
      detectFacesUseCase: mockDetectFaces,
      fileStorageService: mockFileStorage,
    );

    // Create a temp directory and mock path_provider to use it.
    tempDir = await Directory.systemTemp.createTemp('face_test_');

    // Mock path_provider channels so ImageOrientation.normalize works.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (MethodCall call) async {
            if (call.method == 'getApplicationCacheDirectory' ||
                call.method == 'getTemporaryDirectory') {
              return tempDir.path;
            }
            if (call.method == 'getApplicationDocumentsDirectory') {
              return tempDir.path;
            }
            return null;
          },
        );

    // Also handle the macOS variant.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider_macos'),
          (MethodCall call) async {
            return tempDir.path;
          },
        );

    testImagePath = '${tempDir.path}/test_input.jpg';
    final jpegBytes = _createTestJpegBytes();
    await File(testImagePath).writeAsBytes(jpegBytes);
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          null,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider_macos'),
          null,
        );
    await tempDir.delete(recursive: true);
  });

  group('FaceProcessingService', () {
    test(
      'process() throws NoFacesDetectedException when no faces found',
      () async {
        when(() => mockDetectFaces(testImagePath)).thenAnswer((_) async => []);

        expect(
          () => service.process(testImagePath),
          throwsA(isA<NoFacesDetectedException>()),
        );
      },
    );

    test(
      'process() executes pipeline and returns result with correct paths',
      () async {
        // Arrange: one face detected in the 100x100 image.
        when(() => mockDetectFaces(testImagePath)).thenAnswer(
          (_) async => [
            const DetectedFace(boundingBox: Rect.fromLTWH(10, 10, 40, 40)),
          ],
        );

        when(
          () => mockFileStorage.saveOriginal(any()),
        ).thenAnswer((_) async => '/saved/originals/input.jpg');
        when(
          () => mockFileStorage.saveProcessed(any(), any()),
        ).thenAnswer((_) async => '/saved/processed/output.jpg');
        when(
          () => mockFileStorage.saveThumbnail(any(), any()),
        ).thenAnswer((_) async => '/saved/thumbnails/thumb.jpg');

        // Track progress steps.
        final reportedSteps = <ProcessingStep>[];

        // Act
        final result = await service.process(
          testImagePath,
          onProgress: (step, _) => reportedSteps.add(step),
        );

        // Assert: result has correct type and paths.
        expect(result.type, equals(ProcessingType.face));
        expect(result.inputPath, equals('/saved/originals/input.jpg'));
        expect(result.outputPath, equals('/saved/processed/output.jpg'));
        expect(result.thumbnailPath, equals('/saved/thumbnails/thumb.jpg'));
        expect(result.metadata['faceCount'], equals(1));

        // Assert: pipeline steps were reported in expected order.
        expect(reportedSteps, contains(ProcessingStep.detecting));
        expect(reportedSteps, contains(ProcessingStep.analyzing));
        expect(reportedSteps, contains(ProcessingStep.cropping));
        expect(reportedSteps, contains(ProcessingStep.filtering));
        expect(reportedSteps, contains(ProcessingStep.compositing));
        expect(reportedSteps, contains(ProcessingStep.saving));

        // Verify file storage was called.
        verify(() => mockFileStorage.saveOriginal(any())).called(1);
        verify(() => mockFileStorage.saveProcessed(any(), any())).called(1);
        verify(() => mockFileStorage.saveThumbnail(any(), any())).called(1);
      },
    );
  });
}
