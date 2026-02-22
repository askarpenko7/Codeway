import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Utility for compressing images before ML Kit processing.
///
/// Resizes images so the longest side does not exceed [maxDimension] pixels.
/// This reduces memory usage and processing time for ML Kit detectors
/// while preserving enough detail for accurate detection.
///
/// All heavy image work runs in a separate isolate to avoid blocking the
/// UI thread.
abstract final class ImageCompressor {
  /// Maximum dimension (width or height) for images fed to ML Kit.
  ///
  /// 1920 px is sufficient for accurate face detection and text recognition
  /// while keeping memory usage manageable for devices with 2 GB RAM.
  static const int maxDimension = 1920;

  /// Compresses [imageBytes] by resizing if the longest side exceeds
  /// [maxDimension].
  ///
  /// Returns the resized JPEG bytes if the image was larger than
  /// [maxDimension], or `null` if no resizing was needed (the image
  /// already fits within the limit).
  ///
  /// Runs the heavy decode/resize/encode work in a separate isolate.
  static Future<Uint8List?> compressIfNeeded(Uint8List imageBytes) async {
    return Isolate.run(() => _compressInIsolate(imageBytes));
  }

  /// Isolate-safe static function that performs the actual compression.
  ///
  /// Returns `null` if the image already fits within [maxDimension].
  static Uint8List? _compressInIsolate(Uint8List imageBytes) {
    final decoded = img.decodeImage(imageBytes);
    if (decoded == null) {
      throw StateError('Failed to decode image for compression.');
    }

    final longestSide = decoded.width >= decoded.height
        ? decoded.width
        : decoded.height;

    // No compression needed -- image already fits within the limit.
    if (longestSide <= maxDimension) {
      return null;
    }

    // Resize so the longest side equals maxDimension, preserving aspect ratio.
    final img.Image resized;
    if (decoded.width >= decoded.height) {
      resized = img.copyResize(decoded, width: maxDimension);
    } else {
      resized = img.copyResize(decoded, height: maxDimension);
    }

    return Uint8List.fromList(img.encodeJpg(resized, quality: 92));
  }
}
