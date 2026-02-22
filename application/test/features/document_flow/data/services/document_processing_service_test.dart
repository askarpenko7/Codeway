import 'dart:io';

import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;
import 'package:mocktail/mocktail.dart';

import 'package:application/core/services/file_storage_service.dart';
import 'package:application/features/document_flow/data/services/contrast_enhancement_service.dart';
import 'package:application/features/document_flow/data/services/document_processing_service.dart';
import 'package:application/features/document_flow/data/services/edge_detection_service.dart';
import 'package:application/features/document_flow/data/services/pdf_generation_service.dart';
import 'package:application/features/document_flow/data/services/perspective_transform_service.dart';
import 'package:application/features/document_flow/domain/usecases/recognize_text_usecase.dart';
import 'package:application/features/history/domain/enums/processing_type.dart';
import 'package:application/features/processing/domain/models/processing_step.dart';

// ---------------------------------------------------------------------------
// Mocks
// ---------------------------------------------------------------------------

class _MockRecognizeTextUseCase extends Mock implements RecognizeTextUseCase {}

class _MockEdgeDetectionService extends Mock implements EdgeDetectionService {}

class _MockPerspectiveTransformService extends Mock
    implements PerspectiveTransformService {}

class _MockContrastEnhancementService extends Mock
    implements ContrastEnhancementService {}

class _MockPdfGenerationService extends Mock implements PdfGenerationService {}

class _MockFileStorageService extends Mock implements FileStorageService {}

class _MockRecognizedText extends Mock implements RecognizedText {}

class _MockTextBlock extends Mock implements TextBlock {}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

Uint8List _createTestJpegBytes() {
  final image = img.Image(width: 200, height: 300);
  img.fill(image, color: img.ColorRgba8(255, 255, 255, 255));
  return Uint8List.fromList(img.encodeJpg(image, quality: 80));
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockRecognizeTextUseCase mockRecognizeText;
  late _MockEdgeDetectionService mockEdgeDetection;
  late _MockPerspectiveTransformService mockPerspective;
  late _MockContrastEnhancementService mockContrast;
  late _MockPdfGenerationService mockPdfGeneration;
  late _MockFileStorageService mockFileStorage;
  late DocumentProcessingService service;
  late Directory tempDir;
  late String testImagePath;

  setUpAll(() {
    registerFallbackValue(Uint8List(0));
    registerFallbackValue(<TextBlock>[]);
  });

  setUp(() async {
    mockRecognizeText = _MockRecognizeTextUseCase();
    mockEdgeDetection = _MockEdgeDetectionService();
    mockPerspective = _MockPerspectiveTransformService();
    mockContrast = _MockContrastEnhancementService();
    mockPdfGeneration = _MockPdfGenerationService();
    mockFileStorage = _MockFileStorageService();

    service = DocumentProcessingService(
      recognizeTextUseCase: mockRecognizeText,
      edgeDetectionService: mockEdgeDetection,
      perspectiveTransformService: mockPerspective,
      contrastEnhancementService: mockContrast,
      pdfGenerationService: mockPdfGeneration,
      fileStorageService: mockFileStorage,
    );

    tempDir = await Directory.systemTemp.createTemp('doc_test_');

    // Mock path_provider channels.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (MethodCall call) async => tempDir.path,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider_macos'),
          (MethodCall call) async => tempDir.path,
        );

    testImagePath = '${tempDir.path}/test_doc.jpg';
    await File(testImagePath).writeAsBytes(_createTestJpegBytes());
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

  group('DocumentProcessingService', () {
    test(
      'process() throws NoTextDetectedException when no text found',
      () async {
        final mockText = _MockRecognizedText();
        when(() => mockText.text).thenReturn('');
        when(
          () => mockRecognizeText(testImagePath),
        ).thenAnswer((_) async => mockText);

        expect(
          () => service.process(testImagePath),
          throwsA(isA<NoTextDetectedException>()),
        );
      },
    );

    test(
      'process() executes full pipeline and returns result with PDF path',
      () async {
        // Arrange: text is detected.
        final mockTextBlock = _MockTextBlock();
        when(
          () => mockTextBlock.boundingBox,
        ).thenReturn(const Rect.fromLTWH(20, 20, 160, 260));

        final mockText = _MockRecognizedText();
        when(
          () => mockText.text,
        ).thenReturn('Sample Document Title\nBody text');
        when(() => mockText.blocks).thenReturn([mockTextBlock]);

        when(
          () => mockRecognizeText(testImagePath),
        ).thenAnswer((_) async => mockText);

        // Edge detection returns corners.
        when(
          () => mockEdgeDetection.detectEdges(
            any(),
            imageWidth: any(named: 'imageWidth'),
            imageHeight: any(named: 'imageHeight'),
          ),
        ).thenReturn([
          const Offset(10, 10),
          const Offset(190, 10),
          const Offset(190, 290),
          const Offset(10, 290),
        ]);

        // Perspective transform returns JPEG bytes.
        final transformedBytes = _createTestJpegBytes();
        when(
          () => mockPerspective.transform(any(), any()),
        ).thenAnswer((_) async => transformedBytes);

        // Contrast enhancement returns JPEG bytes.
        when(
          () => mockContrast.enhance(any()),
        ).thenAnswer((_) async => transformedBytes);

        // PDF generation returns a path.
        when(
          () => mockPdfGeneration.generatePdf(any(), any()),
        ).thenAnswer((_) async => '/saved/pdfs/document.pdf');

        // File storage mocks.
        when(
          () => mockFileStorage.saveOriginal(any()),
        ).thenAnswer((_) async => '/saved/originals/doc.jpg');
        when(
          () => mockFileStorage.saveProcessed(any(), any()),
        ).thenAnswer((_) async => '/saved/processed/doc_out.jpg');
        when(
          () => mockFileStorage.saveThumbnail(any(), any()),
        ).thenAnswer((_) async => '/saved/thumbnails/doc_thumb.jpg');

        // Track progress.
        final reportedSteps = <ProcessingStep>[];

        // Act
        final result = await service.process(
          testImagePath,
          onProgress: (step, _) => reportedSteps.add(step),
        );

        // Assert: result contains correct paths.
        expect(result.type, equals(ProcessingType.document));
        expect(result.inputPath, equals('/saved/originals/doc.jpg'));
        expect(result.outputPath, equals('/saved/processed/doc_out.jpg'));
        expect(result.thumbnailPath, equals('/saved/thumbnails/doc_thumb.jpg'));
        expect(result.pdfPath, equals('/saved/pdfs/document.pdf'));
        expect(result.metadata['textLength'], greaterThan(0));
        expect(result.metadata['pageCount'], equals(1));

        // Assert: pipeline steps were reported.
        expect(reportedSteps, contains(ProcessingStep.detecting));
        expect(reportedSteps, contains(ProcessingStep.edgeDetecting));
        expect(reportedSteps, contains(ProcessingStep.transforming));
        expect(reportedSteps, contains(ProcessingStep.enhancing));
        expect(reportedSteps, contains(ProcessingStep.generatingPdf));
        expect(reportedSteps, contains(ProcessingStep.saving));

        // Verify all sub-services were called.
        verify(() => mockRecognizeText(testImagePath)).called(1);
        verify(() => mockPdfGeneration.generatePdf(any(), any())).called(1);
        verify(() => mockFileStorage.saveOriginal(any())).called(1);
        verify(() => mockFileStorage.saveProcessed(any(), any())).called(1);
      },
    );
  });
}
