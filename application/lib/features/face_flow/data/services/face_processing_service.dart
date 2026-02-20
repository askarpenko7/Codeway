import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:uuid/uuid.dart';

import 'package:application/core/services/file_storage_service.dart';
import 'package:application/core/utils/image_orientation.dart';
import 'package:application/features/face_flow/domain/models/detected_face.dart';
import 'package:application/features/face_flow/domain/usecases/detect_faces_usecase.dart';
import 'package:application/features/history/domain/enums/processing_type.dart';
import 'package:application/features/processing/domain/models/processing_result.dart';
import 'package:application/features/processing/domain/models/processing_step.dart';

/// Exception thrown when the face-detection step finds zero faces.
///
/// The controller catches this to display the "No Faces Detected" error state
/// with appropriate recovery options (retry or scan-as-document).
class NoFacesDetectedException implements Exception {
  /// Creates a [NoFacesDetectedException] with an optional [message].
  const NoFacesDetectedException([
    this.message = 'No faces were detected in the image.',
  ]);

  /// Human-readable description of the error.
  final String message;

  @override
  String toString() => 'NoFacesDetectedException: $message';
}

/// Service that orchestrates the full face-processing pipeline.
///
/// Pipeline steps:
/// 1. Detect faces via ML Kit ([DetectFacesUseCase])
/// 2. Crop each detected face bounding rectangle from the original image
/// 3. Apply luminance-weighted grayscale filter to each cropped region
/// 4. Composite the grayscale crops back onto the original image
/// 5. Generate a thumbnail (max 200 px on longest side)
/// 6. Save output image and thumbnail via [FileStorageService]
///
/// All heavy image operations (crop, grayscale, composite, thumbnail) run in
/// isolates to avoid blocking the UI thread.
class FaceProcessingService {
  /// Creates a [FaceProcessingService].
  ///
  /// Requires a [DetectFacesUseCase] for ML Kit face detection and a
  /// [FileStorageService] for persisting the output files.
  FaceProcessingService({
    required DetectFacesUseCase detectFacesUseCase,
    required FileStorageService fileStorageService,
  }) : _detectFacesUseCase = detectFacesUseCase,
       _fileStorageService = fileStorageService;

  final DetectFacesUseCase _detectFacesUseCase;
  final FileStorageService _fileStorageService;

  /// Shared UUID generator for unique file names.
  static const _uuid = Uuid();

  /// Runs the complete face-processing pipeline on the image at [imagePath].
  ///
  /// Reports progress via the optional [onProgress] callback, which receives
  /// the current [ProcessingStep] and a progress value between 0.0 and 1.0.
  ///
  /// Returns a [ProcessingResult] containing the paths to the composite
  /// output image, thumbnail, and metadata (face count).
  ///
  /// Throws [NoFacesDetectedException] if no faces are found in the image.
  Future<ProcessingResult> process(
    String imagePath, {
    void Function(ProcessingStep, double)? onProgress,
  }) async {
    // ── Step 1: Detect faces ──────────────────────────────────────────────
    onProgress?.call(ProcessingStep.detecting, 0.1);
    final faces = await _detectFacesUseCase(imagePath);

    if (faces.isEmpty) {
      throw const NoFacesDetectedException();
    }

    onProgress?.call(ProcessingStep.analyzing, 0.2);

    // ── Load the normalized image bytes for isolate processing ───────────
    // The face bounding boxes from DetectFacesUseCase are relative to the
    // orientation-normalized image (EXIF rotation applied to pixel data).
    // We must use the same normalized image for cropping and compositing
    // so that the coordinates match.
    final normalizedPath = await ImageOrientation.normalize(imagePath);
    final originalBytes = await File(normalizedPath).readAsBytes();

    // ── Step 2: Crop face regions ─────────────────────────────────────────
    onProgress?.call(ProcessingStep.cropping, 0.3);
    final croppedFaces = await Isolate.run(
      () => _cropFaces(originalBytes, faces),
    );

    onProgress?.call(ProcessingStep.cropping, 0.4);

    // ── Step 3: Apply grayscale filter to each crop ───────────────────────
    onProgress?.call(ProcessingStep.filtering, 0.5);
    final grayscaleFaces = await Isolate.run(
      () => _applyGrayscale(croppedFaces),
    );

    onProgress?.call(ProcessingStep.filtering, 0.6);

    // ── Step 4: Composite grayscale faces onto original ───────────────────
    onProgress?.call(ProcessingStep.compositing, 0.7);
    final compositeBytes = await Isolate.run(
      () => _composite(originalBytes, grayscaleFaces, faces),
    );

    onProgress?.call(ProcessingStep.compositing, 0.8);

    // ── Step 5: Generate thumbnail ────────────────────────────────────────
    onProgress?.call(ProcessingStep.saving, 0.9);
    final thumbnailBytes = await Isolate.run(
      () => _generateThumbnail(compositeBytes),
    );

    // ── Step 6: Save files ────────────────────────────────────────────────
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
      compositeBytes,
      '$fileId.jpg',
    );
    final thumbnailPath = await _fileStorageService.saveThumbnail(
      thumbnailBytes,
      '${fileId}_thumb.jpg',
    );

    onProgress?.call(ProcessingStep.saving, 1.0);

    return ProcessingResult(
      type: ProcessingType.face,
      inputPath: persistentInputPath,
      outputPath: outputPath,
      thumbnailPath: thumbnailPath,
      metadata: {'faceCount': faces.length},
    );
  }

  /// Releases resources held by the underlying [DetectFacesUseCase].
  Future<void> dispose() async {
    await _detectFacesUseCase.dispose();
  }

  // =========================================================================
  // Isolate-safe static functions
  // =========================================================================
  // These are top-level-style static functions that capture no state beyond
  // their arguments, making them safe to run inside `Isolate.run()`.

  /// Crops face bounding rectangles from the original image.
  ///
  /// Returns a list of JPEG-encoded byte arrays, one per detected face.
  /// Bounding boxes are clamped to the image dimensions to avoid out-of-range
  /// errors when ML Kit returns coordinates that extend beyond the image.
  static List<Uint8List> _cropFaces(
    Uint8List originalBytes,
    List<DetectedFace> faces,
  ) {
    final original = img.decodeImage(originalBytes);
    if (original == null) {
      throw StateError('Failed to decode the source image.');
    }

    final crops = <Uint8List>[];
    for (final face in faces) {
      final rect = face.boundingBox;

      // Clamp coordinates to image bounds.
      final x = rect.left.round().clamp(0, original.width - 1);
      final y = rect.top.round().clamp(0, original.height - 1);
      final w = rect.width.round().clamp(1, original.width - x);
      final h = rect.height.round().clamp(1, original.height - y);

      final cropped = img.copyCrop(original, x: x, y: y, width: w, height: h);
      crops.add(Uint8List.fromList(img.encodeJpg(cropped, quality: 95)));
    }

    return crops;
  }

  /// Applies luminance-weighted grayscale to each cropped face image.
  ///
  /// Returns a list of JPEG-encoded byte arrays with the grayscale filter
  /// applied.
  static List<Uint8List> _applyGrayscale(List<Uint8List> croppedFaces) {
    final results = <Uint8List>[];
    for (final bytes in croppedFaces) {
      final decoded = img.decodeImage(bytes);
      if (decoded == null) continue;
      final gray = img.grayscale(decoded);
      results.add(Uint8List.fromList(img.encodeJpg(gray, quality: 95)));
    }
    return results;
  }

  /// Composites grayscale face crops onto the original image.
  ///
  /// For each face, the corresponding grayscale crop is pasted at the original
  /// bounding-box position. The result is a JPEG-encoded byte array where face
  /// regions are B&W and the background retains original colour.
  static Uint8List _composite(
    Uint8List originalBytes,
    List<Uint8List> grayscaleFaces,
    List<DetectedFace> faces,
  ) {
    final original = img.decodeImage(originalBytes);
    if (original == null) {
      throw StateError('Failed to decode the source image for compositing.');
    }

    for (var i = 0; i < faces.length && i < grayscaleFaces.length; i++) {
      final face = faces[i];
      final grayImage = img.decodeImage(grayscaleFaces[i]);
      if (grayImage == null) continue;

      final x = face.boundingBox.left.round().clamp(0, original.width - 1);
      final y = face.boundingBox.top.round().clamp(0, original.height - 1);

      img.compositeImage(original, grayImage, dstX: x, dstY: y);
    }

    return Uint8List.fromList(img.encodeJpg(original, quality: 90));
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
}
