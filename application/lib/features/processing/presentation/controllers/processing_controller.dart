import 'package:get/get.dart';

import 'package:application/app/routes.dart';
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
/// The actual face and document processing pipelines are not yet wired (M6/M7).
/// For now the controller detects content type and navigates with a placeholder
/// [ProcessingResult].
class ProcessingController extends GetxController {
  ProcessingController({required ContentDetector contentDetector})
      : _contentDetector = contentDetector;

  final ContentDetector _contentDetector;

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
      _setError(
        type: 'generic',
        message: 'No image path provided.',
      );
      return;
    }
    start();
  }

  @override
  void onClose() {
    _contentDetector.dispose();
    super.onClose();
  }

  // ---------------------------------------------------------------------------
  // Public actions
  // ---------------------------------------------------------------------------

  /// Starts (or restarts) the processing pipeline.
  ///
  /// 1. Detects content type via [ContentDetector] (or uses [_forcedType]).
  /// 2. Updates [progress] and [currentStep] as detection completes.
  /// 3. Navigates to the appropriate result route with a placeholder
  ///    [ProcessingResult] on success.
  ///
  /// On failure, sets [hasError], [errorType], and [errorMessage].
  Future<void> start() async {
    _resetState();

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
      progress.value = 0.3;

      // --- Step 2: Validate detection result ---
      // When no faces are found but detection returned face (impossible with
      // current ContentDetector), or when document pipeline detects no text,
      // the actual pipeline (M6/M7) will report these. For now, the
      // ContentDetector defaults to document when nothing is found, so we
      // rely on the forced-type retry paths for the no_faces/no_text states.
      //
      // The ContentDetector already returns the correct type. When the full
      // pipelines are wired in M6/M7, they will call _setError with the
      // specific error types if processing fails.

      // --- Step 3: Simulate pipeline progress (placeholder for M6/M7) ---
      currentStep.value = ProcessingStep.analyzing;
      progress.value = 0.5;
      if (isCancelled.value) return;

      currentStep.value = ProcessingStep.saving;
      progress.value = 1.0;
      if (isCancelled.value) return;

      // --- Step 4: Navigate to result ---
      final result = ProcessingResult(
        type: type,
        inputPath: imagePath,
        outputPath: imagePath, // Placeholder: real output path set in M6/M7
      );

      final route = switch (type) {
        ProcessingType.face => AppRoutes.faceResult,
        ProcessingType.document => AppRoutes.documentResult,
      };

      Get.offNamed(route, arguments: result);
    } catch (e) {
      if (!isCancelled.value) {
        _setError(
          type: 'generic',
          message: e.toString(),
        );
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

  /// Resets all reactive state for a fresh processing run.
  void _resetState() {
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
