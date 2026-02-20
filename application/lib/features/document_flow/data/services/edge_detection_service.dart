import 'dart:math';
import 'dart:ui';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Service that estimates document boundaries from detected text blocks.
///
/// Uses the bounding boxes of ML Kit [TextBlock] instances as a heuristic:
/// it computes the axis-aligned bounding rectangle that contains all text
/// blocks and returns the four corner [Offset]s in clockwise order starting
/// from the top-left.
///
/// This is a simplified edge-detection approach. In a production system this
/// would be replaced by a proper contour-based algorithm (e.g. Canny edge
/// detection followed by Hough line transform) or a dedicated ML model for
/// document boundary detection.
class EdgeDetectionService {
  /// Detects approximate document boundaries from [textBlocks].
  ///
  /// Computes the convex hull of all text-block bounding boxes, then
  /// derives the minimum axis-aligned bounding rectangle from the extreme
  /// points. Returns exactly 4 [Offset] points in clockwise order:
  /// top-left, top-right, bottom-right, bottom-left.
  ///
  /// The [imageWidth] and [imageHeight] parameters are used to add a margin
  /// around the detected text region and to clamp the result to the image
  /// bounds.
  ///
  /// Returns the full image bounds (with a small inset) if [textBlocks] is
  /// empty, so that downstream steps always receive valid corners.
  List<Offset> detectEdges(
    List<TextBlock> textBlocks, {
    required int imageWidth,
    required int imageHeight,
  }) {
    if (textBlocks.isEmpty) {
      // Fall back to full image bounds with a 2% inset.
      final insetX = imageWidth * 0.02;
      final insetY = imageHeight * 0.02;
      return [
        Offset(insetX, insetY),
        Offset(imageWidth - insetX, insetY),
        Offset(imageWidth - insetX, imageHeight - insetY),
        Offset(insetX, imageHeight - insetY),
      ];
    }

    // Gather all corner points from every text block's bounding box.
    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = double.negativeInfinity;
    var maxY = double.negativeInfinity;

    for (final block in textBlocks) {
      final rect = block.boundingBox;
      minX = min(minX, rect.left);
      minY = min(minY, rect.top);
      maxX = max(maxX, rect.right);
      maxY = max(maxY, rect.bottom);
    }

    // Add a 5% margin so the crop does not cut text at the edges.
    final marginX = (maxX - minX) * 0.05;
    final marginY = (maxY - minY) * 0.05;

    // Clamp to image dimensions.
    final left = max(0.0, minX - marginX);
    final top = max(0.0, minY - marginY);
    final right = min(imageWidth.toDouble(), maxX + marginX);
    final bottom = min(imageHeight.toDouble(), maxY + marginY);

    return [
      Offset(left, top), // top-left
      Offset(right, top), // top-right
      Offset(right, bottom), // bottom-right
      Offset(left, bottom), // bottom-left
    ];
  }
}
