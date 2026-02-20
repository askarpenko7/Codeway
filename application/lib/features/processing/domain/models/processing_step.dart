/// Represents a discrete step in the image-processing pipeline.
///
/// Each value corresponds to a phase that the processing orchestrator
/// progresses through. The [label] getter provides a human-readable
/// description suitable for display in the processing screen's progress UI.
enum ProcessingStep {
  /// Initial content-type detection (face vs document).
  detecting,

  /// Analysing detected regions (bounding boxes, text blocks).
  analyzing,

  /// Cropping the region of interest from the source image.
  cropping,

  /// Applying colour filters (e.g. grayscale for face pipeline).
  filtering,

  /// Compositing the processed face crop onto the output canvas.
  compositing,

  /// Running edge detection on a document image.
  edgeDetecting,

  /// Applying perspective correction to a detected document.
  transforming,

  /// Enhancing the final image (contrast, sharpness adjustments).
  enhancing,

  /// Generating a PDF from the processed document image.
  generatingPdf,

  /// Persisting the result to local storage and history database.
  saving;

  /// A human-readable label describing this processing step.
  ///
  /// Intended for display in the processing screen's step indicator.
  String get label => switch (this) {
        ProcessingStep.detecting => 'Detecting content...',
        ProcessingStep.analyzing => 'Analyzing image...',
        ProcessingStep.cropping => 'Cropping face region...',
        ProcessingStep.filtering => 'Applying filters...',
        ProcessingStep.compositing => 'Compositing result...',
        ProcessingStep.edgeDetecting => 'Detecting edges...',
        ProcessingStep.transforming => 'Correcting perspective...',
        ProcessingStep.enhancing => 'Enhancing image...',
        ProcessingStep.generatingPdf => 'Generating PDF...',
        ProcessingStep.saving => 'Saving result...',
      };
}
