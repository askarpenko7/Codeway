import 'dart:io';

import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import 'package:application/features/history/domain/enums/processing_type.dart';

/// Service that determines the content type of an image by running
/// ML Kit face detection and text recognition.
///
/// Detection priority: faces take precedence over text. If both faces and
/// text are found, [ProcessingType.face] is returned. If only text is found,
/// [ProcessingType.document] is returned. If neither is found, the method
/// defaults to [ProcessingType.document] so the user can still attempt
/// document processing.
class ContentDetector {
  /// Creates a [ContentDetector].
  ///
  /// Optionally accepts pre-configured [FaceDetector] and [TextRecognizer]
  /// instances for testing. If omitted, default instances are created.
  ContentDetector({
    FaceDetector? faceDetector,
    TextRecognizer? textRecognizer,
  })  : _faceDetector = faceDetector ??
            FaceDetector(
              options: FaceDetectorOptions(
                enableLandmarks: false,
                enableContours: false,
                enableClassification: false,
                enableTracking: false,
                performanceMode: FaceDetectorMode.fast,
              ),
            ),
        _textRecognizer = textRecognizer ?? TextRecognizer();

  final FaceDetector _faceDetector;
  final TextRecognizer _textRecognizer;

  /// Analyses the image at [imagePath] and returns the detected content type.
  ///
  /// Runs face detection and text recognition concurrently for performance.
  /// Returns [ProcessingType.face] if at least one face is detected (even if
  /// text is also present). Returns [ProcessingType.document] if text is found
  /// but no faces. Defaults to [ProcessingType.document] if neither is found.
  ///
  /// Throws if the image file does not exist.
  Future<ProcessingType> detect(String imagePath) async {
    final file = File(imagePath);
    if (!await file.exists()) {
      throw ArgumentError('Image file does not exist: $imagePath');
    }

    final inputImage = InputImage.fromFilePath(imagePath);

    // Run both detections concurrently for better performance.
    final results = await Future.wait([
      _faceDetector.processImage(inputImage),
      _textRecognizer.processImage(inputImage),
    ]);

    final faces = results[0] as List<Face>;
    final recognizedText = results[1] as RecognizedText;

    // Faces take priority over text when both are detected.
    if (faces.isNotEmpty) {
      return ProcessingType.face;
    }

    if (recognizedText.text.trim().isNotEmpty) {
      return ProcessingType.document;
    }

    // Default to document pipeline when nothing specific is detected.
    return ProcessingType.document;
  }

  /// Releases the resources held by the underlying ML Kit detectors.
  ///
  /// Call this when the detector is no longer needed (e.g. when the
  /// processing controller is disposed).
  Future<void> dispose() async {
    await _faceDetector.close();
    await _textRecognizer.close();
  }
}
