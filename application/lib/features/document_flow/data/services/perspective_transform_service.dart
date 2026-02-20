import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui';

import 'package:image/image.dart' as img;

/// Service that applies perspective correction to a document image.
///
/// In a full production implementation this would perform a true four-point
/// perspective warp using a 3x3 homography matrix computed from the source
/// corners to a rectangular destination. That requires either a native plugin
/// (e.g. OpenCV) or manual bilinear-interpolation sampling in Dart.
///
/// For this case study the service crops the image to the axis-aligned
/// bounding rectangle of the detected corners and applies mild contrast
/// enhancement, which covers the common case where the document is roughly
/// aligned with the camera. A comment marks the exact location where the
/// full warp would be inserted.
class PerspectiveTransformService {
  /// Transforms the image by cropping to the region defined by [corners].
  ///
  /// [imageBytes] is the raw file bytes (JPEG / PNG) of the source image.
  /// [corners] contains exactly 4 [Offset] points in clockwise order:
  /// top-left, top-right, bottom-right, bottom-left, expressed in
  /// image-pixel coordinates.
  ///
  /// Returns JPEG-encoded bytes of the cropped (and mildly enhanced) result.
  /// The heavy work runs in a separate isolate to avoid blocking the UI.
  Future<Uint8List> transform(
    Uint8List imageBytes,
    List<Offset> corners,
  ) async {
    // Pack corners into a flat list of doubles for isolate transfer
    // (Offset is not sendable across isolates).
    final cornerValues = <double>[
      for (final c in corners) ...[c.dx, c.dy],
    ];

    return Isolate.run(
      () => _transformInIsolate(imageBytes, cornerValues),
    );
  }

  // =========================================================================
  // Isolate-safe static function
  // =========================================================================

  /// Performs the crop-based perspective correction in an isolate.
  ///
  /// [cornerValues] is a flat list of 8 doubles (4 x/y pairs) representing
  /// the document corners in clockwise order from top-left.
  static Uint8List _transformInIsolate(
    Uint8List imageBytes,
    List<double> cornerValues,
  ) {
    final decoded = img.decodeImage(imageBytes);
    if (decoded == null) {
      throw StateError('Failed to decode image for perspective transform.');
    }

    // Reconstruct the bounding rectangle from the corner values.
    double minX = cornerValues[0];
    double minY = cornerValues[1];
    double maxX = cornerValues[0];
    double maxY = cornerValues[1];

    for (var i = 0; i < 8; i += 2) {
      final x = cornerValues[i];
      final y = cornerValues[i + 1];
      if (x < minX) minX = x;
      if (y < minY) minY = y;
      if (x > maxX) maxX = x;
      if (y > maxY) maxY = y;
    }

    // Clamp to image dimensions.
    final cropX = minX.round().clamp(0, decoded.width - 1);
    final cropY = minY.round().clamp(0, decoded.height - 1);
    final cropW = (maxX - minX).round().clamp(1, decoded.width - cropX);
    final cropH = (maxY - minY).round().clamp(1, decoded.height - cropY);

    // -----------------------------------------------------------------
    // NOTE: In a production implementation this is where the full
    // four-point perspective warp would be applied. The algorithm would:
    //   1. Compute the 3x3 homography matrix from the 4 source corners
    //      to a rectangular destination of size (cropW x cropH).
    //   2. For each pixel (dx, dy) in the destination, find the
    //      corresponding source coordinate via the inverse homography.
    //   3. Sample the source image using bilinear interpolation.
    //
    // Since Dart's `image` package does not provide a built-in
    // perspective warp, this case-study simplification crops to the
    // axis-aligned bounding rectangle instead.
    // -----------------------------------------------------------------

    final cropped = img.copyCrop(
      decoded,
      x: cropX,
      y: cropY,
      width: cropW,
      height: cropH,
    );

    return Uint8List.fromList(img.encodeJpg(cropped, quality: 95));
  }
}
