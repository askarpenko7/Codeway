import 'dart:io';

import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import 'package:application/core/utils/image_orientation.dart';
import 'package:application/features/face_flow/domain/models/detected_face.dart';

/// Use case that detects human faces in an image file.
///
/// Wraps ML Kit's [FaceDetector] and maps the results to domain-level
/// [DetectedFace] models. The detector is created once and reused across
/// calls; call [dispose] when the use case is no longer needed.
///
/// Before running face detection, the image is normalized via
/// [ImageOrientation.normalize] to apply any EXIF rotation to the actual
/// pixel data. This prevents ML Kit from failing to detect faces in
/// camera-captured photos that have non-trivial EXIF orientation (a
/// well-known issue on iOS where `InputImage.fromFilePath` does not
/// always respect orientation metadata correctly).
class DetectFacesUseCase {
  /// Creates a [DetectFacesUseCase].
  ///
  /// Optionally accepts a pre-configured [FaceDetector] instance for
  /// testing. If omitted, a default detector optimised for accuracy
  /// is created (accuracy mode improves bounding-box precision at a
  /// small speed cost, which is acceptable for single-image processing).
  DetectFacesUseCase({FaceDetector? faceDetector})
      : _faceDetector = faceDetector ??
            FaceDetector(
              options: FaceDetectorOptions(
                enableLandmarks: false,
                enableContours: false,
                enableClassification: false,
                enableTracking: false,
                performanceMode: FaceDetectorMode.accurate,
              ),
            );

  final FaceDetector _faceDetector;

  /// Detects faces in the image at [imagePath].
  ///
  /// The image is first normalized to apply EXIF orientation to the
  /// pixel data (runs in an isolate to avoid blocking the UI thread).
  /// This ensures ML Kit receives an upright image regardless of how
  /// the camera or image picker saved the file.
  ///
  /// Returns a list of [DetectedFace] instances, one per detected face.
  /// The list is empty when no faces are found.
  ///
  /// Throws [ArgumentError] if the image file does not exist.
  Future<List<DetectedFace>> call(String imagePath) async {
    final file = File(imagePath);
    if (!await file.exists()) {
      throw ArgumentError('Image file does not exist: $imagePath');
    }

    // Normalize EXIF orientation so ML Kit sees upright pixel data.
    final normalizedPath = await ImageOrientation.normalize(imagePath);

    // TODO(debug): Remove debug logging before release.
    ImageOrientation.debugLog(
      '[DetectFacesUseCase] original=$imagePath, '
      'normalized=$normalizedPath, '
      'sameFile=${imagePath == normalizedPath}',
    );

    final inputImage = InputImage.fromFilePath(normalizedPath);
    final faces = await _faceDetector.processImage(inputImage);

    // TODO(debug): Remove debug logging before release.
    ImageOrientation.debugLog(
      '[DetectFacesUseCase] ML Kit found ${faces.length} face(s)',
    );
    for (final face in faces) {
      ImageOrientation.debugLog(
        '[DetectFacesUseCase]   bbox=${face.boundingBox}',
      );
    }

    return faces
        .map(
          (face) => DetectedFace(boundingBox: face.boundingBox),
        )
        .toList();
  }

  /// Releases the resources held by the underlying [FaceDetector].
  ///
  /// Call this when the use case is no longer needed (e.g. when the
  /// owning controller is disposed).
  Future<void> dispose() async {
    await _faceDetector.close();
  }
}
