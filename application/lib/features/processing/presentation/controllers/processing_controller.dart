import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:get/get.dart';

import 'package:application/app/routes.dart';
import 'package:application/core/utils/image_orientation.dart';
import 'package:application/features/document_flow/data/services/document_processing_service.dart';
import 'package:application/features/face_flow/data/services/face_processing_service.dart';
import 'package:application/features/history/domain/enums/processing_type.dart';
import 'package:application/features/processing/data/services/content_detector.dart';
import 'package:application/features/processing/domain/models/processing_result.dart';
import 'package:application/features/processing/domain/models/processing_step.dart';

/// Controller that orchestrates the image-processing flow.
///
/// Receives an image path via [Get.arguments], runs content detection using
/// [ContentDetector], tracks progress through observable state, and navigates
/// to the appropriate result screen on success. Handles three error variants:
/// `no_faces`, `no_text`, and `generic`.
///
/// The face pipeline is wired via [FaceProcessingService]. The document
/// pipeline is wired via [DocumentProcessingService].
class ProcessingController extends GetxController {
  ProcessingController({
    required ContentDetector contentDetector,
    required FaceProcessingService faceProcessingService,
    required DocumentProcessingService documentProcessingService,
  }) : _contentDetector = contentDetector,
       _faceProcessingService = faceProcessingService,
       _documentProcessingService = documentProcessingService;

  final ContentDetector _contentDetector;
  final FaceProcessingService _faceProcessingService;
  final DocumentProcessingService _documentProcessingService;

  // ---------------------------------------------------------------------------
  // Reactive state
  // ---------------------------------------------------------------------------

  /// The current step in the processing pipeline.
  final Rx<ProcessingStep> currentStep = ProcessingStep.detecting.obs;

  /// Overall progress from 0.0 to 1.0.
  final RxDouble progress = 0.0.obs;

  /// Whether the user has cancelled the processing.
  final RxBool isCancelled = false.obs;

  /// Whether an error has occurred during processing.
  final RxBool hasError = false.obs;

  /// Human-readable error message for display in the UI.
  final RxString errorMessage = ''.obs;

  /// Error category: `no_faces`, `no_text`, or `generic`.
  ///
  /// Used by the processing screen to display the correct error state
  /// (each has different copy, icon, and fallback action buttons).
  final RxString errorType = ''.obs;

  /// The detected content type, or `null` before detection completes.
  final Rx<ProcessingType?> detectedType = Rx<ProcessingType?>(null);

  // ---------------------------------------------------------------------------
  // Internal state
  // ---------------------------------------------------------------------------

  /// The absolute path to the image being processed.
  late final String imagePath;

  /// Optional forced processing type override (used by retry-as fallbacks).
  ProcessingType? _forcedType;

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  @override
  void onInit() {
    super.onInit();
    imagePath = Get.arguments as String? ?? '';
    if (imagePath.isEmpty) {
      _setError(type: 'generic', message: 'No image path provided.');
      return;
    }
    start();
  }

  @override
  void onClose() {
    // Cancel any in-progress processing so isolate callbacks do not attempt
    // to update disposed reactive state.
    isCancelled.value = true;

    // Dispose ML Kit detectors held by the processing services.
    _faceProcessingService.dispose();
    _documentProcessingService.dispose();

    // Clear the normalized/compressed image cache to free disk space.
    ImageOrientation.clearCache();

    // Evict cached images from Flutter's in-memory image cache to reduce
    // memory pressure after navigating away from the processing screen.
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();

    super.onClose();
  }

  // ---------------------------------------------------------------------------
  // Public actions
  // ---------------------------------------------------------------------------

  /// Starts (or restarts) the processing pipeline.
  ///
  /// 1. Detects content type via [ContentDetector] (or uses [_forcedType]).
  /// 2. Runs the appropriate pipeline (face via [FaceProcessingService],
  ///    document via [DocumentProcessingService]).
  /// 3. Updates [progress] and [currentStep] as the pipeline progresses.
  /// 4. Navigates to the result screen on success.
  ///
  /// On failure, sets [hasError], [errorType], and [errorMessage].
  /// Catches [NoFacesDetectedException] for the `no_faces` state and
  /// [NoTextDetectedException] for the `no_text` state.
  Future<void> start() async {
    _resetProcessingState();

    // Validate the image file before processing.
    if (!_validateImageFile()) return;

    try {
      // --- Step 1: Content detection ---
      currentStep.value = ProcessingStep.detecting;
      progress.value = 0.1;

      final ProcessingType type;
      if (_forcedType != null) {
        type = _forcedType!;
        _forcedType = null;
      } else {
        type = await _contentDetector.detect(imagePath);
      }

      if (isCancelled.value) return;

      detectedType.value = type;

      // --- Step 2: Run the appropriate pipeline ---
      final ProcessingResult result;

      switch (type) {
        case ProcessingType.face:
          result = await _faceProcessingService.process(
            imagePath,
            onProgress: (step, value) {
              if (!isCancelled.value) {
                currentStep.value = step;
                progress.value = value;
              }
            },
          );
        case ProcessingType.document:
          result = await _documentProcessingService.process(
            imagePath,
            onProgress: (step, value) {
              if (!isCancelled.value) {
                currentStep.value = step;
                progress.value = value;
              }
            },
          );
      }

      if (isCancelled.value) return;

      // --- Step 3: Navigate to result ---
      final route = switch (result.type) {
        ProcessingType.face => AppRoutes.faceResult,
        ProcessingType.document => AppRoutes.documentResult,
      };

      Get.offNamed(route, arguments: result);
    } on NoFacesDetectedException {
      if (!isCancelled.value) {
        _setError(
          type: 'no_faces',
          message: 'No faces were detected in the image.',
        );
      }
    } on NoTextDetectedException {
      if (!isCancelled.value) {
        _setError(
          type: 'no_text',
          message: 'No text was detected in the image.',
        );
      }
    } catch (e) {
      if (!isCancelled.value) {
        _setError(type: 'generic', message: e.toString());
      }
    }
  }

  /// Cancels the current processing and navigates back to the home screen.
  void cancel() {
    isCancelled.value = true;
    Get.offAllNamed(AppRoutes.home);
  }

  /// Retries processing with the same image from the beginning.
  void retryProcessing() {
    _forcedType = null;
    start();
  }

  /// Retries processing the same image, forcing the document pipeline.
  ///
  /// Used as a fallback action on the "No Faces Detected" error state
  /// ("Scan as Document" button).
  void retryAsDocument() {
    _forcedType = ProcessingType.document;
    start();
  }

  /// Retries processing the same image, forcing the face pipeline.
  ///
  /// Used as a fallback action on the "No Text Found" error state
  /// ("Process as Face" button).
  void retryAsFace() {
    _forcedType = ProcessingType.face;
    start();
  }

  /// Navigates back so the user can pick a different image.
  ///
  /// Pops back to the previous screen (camera or gallery picker).
  void pickAnotherImage() {
    Get.back();
  }

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  /// Validates that the image file exists, is non-empty, and has a recognized
  /// image extension. Sets an error state and returns `false` if invalid.
  bool _validateImageFile() {
    final file = File(imagePath);

    if (!file.existsSync()) {
      _setError(
        type: 'generic',
        message: 'The image file does not exist or has been deleted.',
      );
      return false;
    }

    final lengthBytes = file.lengthSync();
    if (lengthBytes == 0) {
      _setError(
        type: 'generic',
        message: 'The image file is empty or corrupted.',
      );
      return false;
    }

    final ext = imagePath.split('.').last.toLowerCase();
    const validExtensions = {
      'jpg',
      'jpeg',
      'png',
      'gif',
      'bmp',
      'webp',
      'heic',
      'heif',
    };
    if (!validExtensions.contains(ext)) {
      _setError(type: 'generic', message: 'Unsupported image format: .$ext');
      return false;
    }

    return true;
  }

  /// Resets all reactive state for a fresh processing run.
  void _resetProcessingState() {
    currentStep.value = ProcessingStep.detecting;
    progress.value = 0.0;
    isCancelled.value = false;
    hasError.value = false;
    errorMessage.value = '';
    errorType.value = '';
    detectedType.value = null;
  }

  /// Sets the error state with the given [type] and [message].
  void _setError({required String type, required String message}) {
    hasError.value = true;
    errorType.value = type;
    errorMessage.value = message;
  }
}
