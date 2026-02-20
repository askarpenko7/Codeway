import 'dart:ui';

/// A single face detected in an image.
///
/// This is a plain Dart domain model with no framework dependencies.
/// It holds the bounding box rectangle and detection confidence for
/// a face found by the ML Kit face detector.
class DetectedFace {
  /// Creates a [DetectedFace].
  ///
  /// [boundingBox] is the axis-aligned rectangle enclosing the face,
  /// expressed in image-pixel coordinates. [confidence] is a value
  /// between 0.0 and 1.0 indicating how confident the detector is
  /// that the region contains a face. If the underlying detector does
  /// not provide a confidence score, this defaults to 1.0.
  const DetectedFace({
    required this.boundingBox,
    this.confidence = 1.0,
  });

  /// The axis-aligned bounding rectangle of the detected face.
  ///
  /// The origin (0, 0) is the upper-left corner of the image.
  final Rect boundingBox;

  /// Detection confidence between 0.0 and 1.0.
  ///
  /// Defaults to 1.0 when the detector does not provide a score.
  final double confidence;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DetectedFace &&
        other.boundingBox == boundingBox &&
        other.confidence == confidence;
  }

  @override
  int get hashCode => Object.hash(boundingBox, confidence);

  @override
  String toString() =>
      'DetectedFace(boundingBox: $boundingBox, confidence: $confidence)';
}
