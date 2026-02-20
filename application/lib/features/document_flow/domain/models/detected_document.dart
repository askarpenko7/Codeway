import 'dart:ui';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// A document detected in an image.
///
/// This domain model holds the results of edge detection (corner points)
/// and OCR (recognized text and text blocks). It is produced by the
/// document processing pipeline and consumed by the result screen.
///
/// Note: [TextBlock] is from the `google_mlkit_text_recognition` package.
/// In a larger project the domain layer would define its own text-block
/// abstraction, but for this case study the ML Kit type is used directly
/// to keep the model aligned with the DEV_PLAN specification and to
/// avoid unnecessary mapping overhead.
class DetectedDocument {
  /// Creates a [DetectedDocument].
  ///
  /// [corners] contains exactly 4 [Offset] points representing the
  /// document boundary in clockwise order starting from the top-left
  /// corner, expressed in image-pixel coordinates.
  ///
  /// [recognizedText] is the full concatenated text extracted from the
  /// document. It may be empty if OCR found no text.
  ///
  /// [textBlocks] is the list of individual text blocks detected by
  /// ML Kit, each with its own bounding box and content. The list is
  /// empty when no text is recognized.
  const DetectedDocument({
    required this.corners,
    required this.recognizedText,
    required this.textBlocks,
  });

  /// The 4 corner points of the detected document boundary.
  ///
  /// Points are in clockwise order starting from the top-left corner,
  /// expressed in image-pixel coordinates. The origin (0, 0) is the
  /// upper-left corner of the image.
  final List<Offset> corners;

  /// The full text recognized in the document.
  ///
  /// This is the concatenation of all text blocks. It is empty when
  /// OCR did not find any text.
  final String recognizedText;

  /// The individual text blocks detected by ML Kit.
  ///
  /// Each block contains its own text content, bounding box, and
  /// constituent lines. The list is empty when no text is recognized.
  final List<TextBlock> textBlocks;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! DetectedDocument) return false;

    if (corners.length != other.corners.length) return false;
    for (var i = 0; i < corners.length; i++) {
      if (corners[i] != other.corners[i]) return false;
    }

    if (recognizedText != other.recognizedText) return false;

    if (textBlocks.length != other.textBlocks.length) return false;
    for (var i = 0; i < textBlocks.length; i++) {
      if (textBlocks[i] != other.textBlocks[i]) return false;
    }

    return true;
  }

  @override
  int get hashCode => Object.hash(
        Object.hashAll(corners),
        recognizedText,
        Object.hashAll(textBlocks),
      );

  @override
  String toString() =>
      'DetectedDocument(corners: $corners, '
      'recognizedText: "${recognizedText.length > 50 ? '${recognizedText.substring(0, 50)}...' : recognizedText}", '
      'textBlocks: ${textBlocks.length} blocks)';
}
