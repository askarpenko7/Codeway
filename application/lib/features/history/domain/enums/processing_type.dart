/// The type of processing applied to an image.
///
/// Used to distinguish between face-detection and document-scanning
/// pipelines throughout the application.
enum ProcessingType {
  /// Face detection, crop, and grayscale composite pipeline.
  face,

  /// Document edge detection, perspective transform, and PDF export pipeline.
  document,
}
