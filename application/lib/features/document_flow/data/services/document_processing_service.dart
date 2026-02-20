import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:uuid/uuid.dart';

import 'package:application/core/services/file_storage_service.dart';
import 'package:application/core/utils/image_orientation.dart';
import 'package:application/features/document_flow/data/services/contrast_enhancement_service.dart';
import 'package:application/features/document_flow/data/services/edge_detection_service.dart';
import 'package:application/features/document_flow/data/services/pdf_generation_service.dart';
import 'package:application/features/document_flow/data/services/perspective_transform_service.dart';
import 'package:application/features/document_flow/domain/usecases/recognize_text_usecase.dart';
import 'package:application/features/history/domain/enums/processing_type.dart';
import 'package:application/features/processing/domain/models/processing_result.dart';
import 'package:application/features/processing/domain/models/processing_step.dart';

/// Exception thrown when the text-recognition step finds no text in the image.
///
/// The controller catches this to display the "No Text Found" error state
/// with appropriate recovery options (retry or process-as-face).
class NoTextDetectedException implements Exception {
  /// Creates a [NoTextDetectedException] with an optional [message].
  const NoTextDetectedException([
    this.message = 'No text was detected in the image.',
  ]);

  /// Human-readable description of the error.
  final String message;

  @override
  String toString() => 'NoTextDetectedException: $message';
}

/// Service that orchestrates the full document-processing pipeline.
///
/// Pipeline steps:
/// 1. Recognize text via ML Kit ([RecognizeTextUseCase])
/// 2. Detect document edges from text block bounding boxes
/// 3. Apply perspective transform (crop to detected bounds)
/// 4. Enhance contrast for improved readability
/// 5. Generate PDF from the processed image
/// 6. Generate a thumbnail (max 200 px on longest side)
/// 7. Save all output files via [FileStorageService]
///
/// Heavy image operations (transform, enhance, thumbnail) run in isolates
/// to avoid blocking the UI thread.
class DocumentProcessingService {
  /// Creates a [DocumentProcessingService].
  ///
  /// Requires all sub-services for each pipeline stage and a
  /// [FileStorageService] for persisting output files.
  DocumentProcessingService({
    required RecognizeTextUseCase recognizeTextUseCase,
    required EdgeDetectionService edgeDetectionService,
    required PerspectiveTransformService perspectiveTransformService,
    required ContrastEnhancementService contrastEnhancementService,
    required PdfGenerationService pdfGenerationService,
    required FileStorageService fileStorageService,
  }) : _recognizeTextUseCase = recognizeTextUseCase,
       _edgeDetectionService = edgeDetectionService,
       _perspectiveTransformService = perspectiveTransformService,
       _contrastEnhancementService = contrastEnhancementService,
       _pdfGenerationService = pdfGenerationService,
       _fileStorageService = fileStorageService;

  final RecognizeTextUseCase _recognizeTextUseCase;
  final EdgeDetectionService _edgeDetectionService;
  final PerspectiveTransformService _perspectiveTransformService;
  final ContrastEnhancementService _contrastEnhancementService;
  final PdfGenerationService _pdfGenerationService;
  final FileStorageService _fileStorageService;

  /// Shared UUID generator for unique file names.
  static const _uuid = Uuid();

  /// Runs the complete document-processing pipeline on the image at
  /// [imagePath].
  ///
  /// Reports progress via the optional [onProgress] callback, which receives
  /// the current [ProcessingStep] and a progress value between 0.0 and 1.0.
  ///
  /// Returns a [ProcessingResult] containing paths to the processed image,
  /// PDF, thumbnail, and metadata (text length, page count).
  ///
  /// Throws [NoTextDetectedException] if no text is found in the image.
  Future<ProcessingResult> process(
    String imagePath, {
    void Function(ProcessingStep, double)? onProgress,
  }) async {
    // -- Step 1: Recognize text (0.0 -> 0.15) --------------------------------
    onProgress?.call(ProcessingStep.detecting, 0.05);
    final recognizedText = await _recognizeTextUseCase(imagePath);

    if (recognizedText.text.trim().isEmpty) {
      throw const NoTextDetectedException();
    }

    onProgress?.call(ProcessingStep.detecting, 0.15);

    // -- Step 2: Detect edges from text blocks (0.15 -> 0.3) ------------------
    onProgress?.call(ProcessingStep.edgeDetecting, 0.2);

    // The text block bounding boxes from RecognizeTextUseCase are relative
    // to the orientation-normalized image (EXIF rotation applied to pixel
    // data). We must use the same normalized image for edge detection,
    // perspective transform, and all subsequent pixel operations so that
    // the coordinates match.
    final normalizedPath = await ImageOrientation.normalize(imagePath);
    final originalBytes = await File(normalizedPath).readAsBytes();
    final imageDimensions = await Isolate.run(
      () => _getImageDimensions(originalBytes),
    );

    final corners = _edgeDetectionService.detectEdges(
      recognizedText.blocks,
      imageWidth: imageDimensions[0],
      imageHeight: imageDimensions[1],
    );

    onProgress?.call(ProcessingStep.edgeDetecting, 0.3);

    // -- Step 3: Perspective transform (0.3 -> 0.5) ---------------------------
    onProgress?.call(ProcessingStep.transforming, 0.35);
    final transformedBytes = await _perspectiveTransformService.transform(
      originalBytes,
      corners,
    );

    onProgress?.call(ProcessingStep.transforming, 0.5);

    // -- Step 4: Contrast enhancement (0.5 -> 0.65) ---------------------------
    onProgress?.call(ProcessingStep.enhancing, 0.55);
    final enhancedBytes = await _contrastEnhancementService.enhance(
      transformedBytes,
    );

    onProgress?.call(ProcessingStep.enhancing, 0.65);

    // -- Step 5: Generate PDF (0.65 -> 0.8) -----------------------------------
    onProgress?.call(ProcessingStep.generatingPdf, 0.7);

    // Derive a title from the first line of recognized text.
    final title = _deriveTitle(recognizedText.text);
    final pdfPath = await _pdfGenerationService.generatePdf(
      enhancedBytes,
      title,
    );

    onProgress?.call(ProcessingStep.generatingPdf, 0.8);

    // -- Step 6: Generate thumbnail (0.8 -> 0.9) -----------------------------
    onProgress?.call(ProcessingStep.saving, 0.85);
    final thumbnailBytes = await Isolate.run(
      () => _generateThumbnail(enhancedBytes),
    );

    onProgress?.call(ProcessingStep.saving, 0.9);

    // -- Step 7: Save all files (0.9 -> 1.0) ----------------------------------
    final fileId = _uuid.v4();

    // Copy the orientation-normalized input image to persistent storage so
    // it survives app restarts. We use normalizedPath (not the raw camera
    // path) because the original may be in a temp directory that iOS purges
    // between launches, and using the normalized version ensures the stored
    // "before" image has correct pixel orientation without EXIF dependency.
    final persistentInputPath = await _fileStorageService.saveOriginal(
      normalizedPath,
    );

    final outputPath = await _fileStorageService.saveProcessed(
      enhancedBytes,
      '$fileId.jpg',
    );
    final thumbnailPath = await _fileStorageService.saveThumbnail(
      thumbnailBytes,
      '${fileId}_thumb.jpg',
    );

    onProgress?.call(ProcessingStep.saving, 1.0);

    return ProcessingResult(
      type: ProcessingType.document,
      inputPath: persistentInputPath,
      outputPath: outputPath,
      thumbnailPath: thumbnailPath,
      pdfPath: pdfPath,
      metadata: {
        'textLength': recognizedText.text.length,
        'pageCount': 1,
        'pageTitle': title,
        'recognizedText': recognizedText.text,
      },
    );
  }

  /// Releases resources held by the underlying [RecognizeTextUseCase].
  Future<void> dispose() async {
    await _recognizeTextUseCase.dispose();
  }

  // =========================================================================
  // Isolate-safe static functions
  // =========================================================================

  /// Returns [width, height] of the decoded image.
  ///
  /// Runs inside an isolate to avoid decoding on the UI thread.
  static List<int> _getImageDimensions(Uint8List imageBytes) {
    final decoded = img.decodeImage(imageBytes);
    if (decoded == null) {
      throw StateError('Failed to decode image to read dimensions.');
    }
    return [decoded.width, decoded.height];
  }

  /// Generates a thumbnail by resizing the image so the longest side is at
  /// most 200 pixels.
  ///
  /// Returns JPEG-encoded bytes of the resized image.
  static Uint8List _generateThumbnail(Uint8List imageBytes) {
    final decoded = img.decodeImage(imageBytes);
    if (decoded == null) {
      throw StateError('Failed to decode image for thumbnail generation.');
    }

    const maxDimension = 200;
    final img.Image thumbnail;

    if (decoded.width >= decoded.height) {
      thumbnail = img.copyResize(decoded, width: maxDimension);
    } else {
      thumbnail = img.copyResize(decoded, height: maxDimension);
    }

    return Uint8List.fromList(img.encodeJpg(thumbnail, quality: 85));
  }

  // =========================================================================
  // Private helpers
  // =========================================================================

  /// Derives a short title from the recognised text.
  ///
  /// Takes the first non-empty line, trims it, and caps at 60 characters.
  /// Falls back to "Scanned Document" if no usable line is found.
  static String _deriveTitle(String fullText) {
    final lines = fullText.split('\n');
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isNotEmpty) {
        return trimmed.length > 60 ? '${trimmed.substring(0, 57)}...' : trimmed;
      }
    }
    return 'Scanned Document';
  }
}
