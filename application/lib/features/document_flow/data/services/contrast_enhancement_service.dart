import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Service that enhances document images for improved text readability.
///
/// Applies brightness and contrast adjustments designed to make dark text
/// on a light background stand out more clearly. This produces a cleaner
/// document scan suitable for PDF export and archival.
///
/// All pixel-level processing runs in a separate isolate to avoid blocking
/// the UI thread.
class ContrastEnhancementService {
  /// Enhances the readability of a document image.
  ///
  /// [imageBytes] is the JPEG/PNG-encoded bytes of the image to enhance.
  ///
  /// The enhancement pipeline:
  /// 1. Normalises pixel values to use the full 0-255 range.
  /// 2. Applies a contrast boost (1.3x).
  /// 3. Applies a slight brightness increase (+10) to whiten the background.
  ///
  /// Returns JPEG-encoded bytes of the enhanced image.
  Future<Uint8List> enhance(Uint8List imageBytes) async {
    return Isolate.run(() => _enhanceInIsolate(imageBytes));
  }

  // =========================================================================
  // Isolate-safe static function
  // =========================================================================

  /// Performs contrast enhancement inside an isolate.
  static Uint8List _enhanceInIsolate(Uint8List imageBytes) {
    final decoded = img.decodeImage(imageBytes);
    if (decoded == null) {
      throw StateError('Failed to decode image for contrast enhancement.');
    }

    // Step 1: Normalize the image to use the full dynamic range.
    final normalized = img.normalize(decoded, min: 0, max: 255);

    // Step 2: Boost contrast. The `adjustColor` function applies a
    // per-channel contrast multiplier centred on 128.
    final contrasted = img.adjustColor(normalized, contrast: 1.3);

    // Step 3: Slight brightness increase to whiten the document background.
    final brightened = img.adjustColor(contrasted, brightness: 1.05);

    return Uint8List.fromList(img.encodeJpg(brightened, quality: 95));
  }
}
