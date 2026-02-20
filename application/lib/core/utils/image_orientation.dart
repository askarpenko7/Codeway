import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Utility for normalizing EXIF orientation in image files.
///
/// Camera-captured photos on iOS (and some Android devices) embed EXIF
/// orientation metadata rather than physically rotating the pixel data.
/// ML Kit's face detector can fail to detect faces in images that have
/// non-trivial EXIF orientation because it does not always respect the
/// orientation flag correctly.
///
/// This utility decodes the image (which the `image` package v4 auto-
/// rotates based on EXIF during decode), then re-encodes it as an
/// upright JPEG. The resulting file has pixel data matching what a human
/// sees and no residual EXIF orientation tag, so ML Kit can process it
/// reliably.
///
/// **Important:** The `image` package v4 bakes EXIF orientation into the
/// pixel data during JPEG decoding and clears the orientation tag from
/// the decoded [img.Image]. Therefore checking `decoded.exif` after
/// [img.decodeImage] will ALWAYS show no orientation -- the raw file
/// bytes must be inspected instead (via [img.decodeJpgExif]).
///
/// The heavy image decoding and re-encoding runs in an isolate to avoid
/// blocking the UI thread.
abstract final class ImageOrientation {
  /// Returns a file path to an orientation-normalized copy of [imagePath].
  ///
  /// If the image has no EXIF orientation (or orientation == 1, meaning
  /// already upright), the original [imagePath] is returned unchanged and
  /// no temporary file is created.
  ///
  /// The temporary file is placed in the system temp directory and should
  /// be cleaned up by the caller when no longer needed. In practice, the
  /// OS will eventually reclaim temp files.
  ///
  /// Throws [ArgumentError] if the file does not exist.
  /// Throws [StateError] if the image cannot be decoded.
  static Future<String> normalize(String imagePath) async {
    final file = File(imagePath);
    if (!await file.exists()) {
      throw ArgumentError('Image file does not exist: $imagePath');
    }

    // Check if a normalized version already exists from a previous call
    // in this pipeline run. This avoids redundant decode+encode cycles
    // when multiple services normalize the same image (e.g. content
    // detection followed by face/document processing).
    final tempDir = await getTemporaryDirectory();
    final baseName = p.basenameWithoutExtension(imagePath);
    final tempFile = File(p.join(tempDir.path, '${baseName}_normalized.jpg'));

    if (await tempFile.exists()) {
      debugLog('[ImageOrientation] Cache hit: ${tempFile.path}');
      return tempFile.path;
    }

    final originalBytes = await file.readAsBytes();

    // Run the heavy decode + bake + encode in an isolate.
    final result = await Isolate.run(
      () => _normalizeBytes(originalBytes),
    );

    // If null, no rotation was needed -- return original path.
    if (result == null) {
      debugLog('[ImageOrientation] No rotation needed for: $imagePath');
      return imagePath;
    }

    // Write normalized bytes to a temp file.
    await tempFile.writeAsBytes(result);

    debugLog(
      '[ImageOrientation] Normalized image written to: ${tempFile.path} '
      '(${result.length} bytes)',
    );
    return tempFile.path;
  }

  /// Decodes the image, applies EXIF orientation to the pixel data, and
  /// re-encodes as JPEG.
  ///
  /// **Key insight:** The `image` package v4 already bakes EXIF orientation
  /// into pixel data during JPEG decoding and clears the orientation tag
  /// from the decoded [img.Image]. Therefore we CANNOT check
  /// `decoded.exif.imageIfd.hasOrientation` -- it will always be false.
  ///
  /// Instead, we read the raw EXIF from the original bytes using
  /// [img.decodeJpgExif] (which parses only the EXIF APP1 segment without
  /// full image decoding) to determine if the file has non-trivial
  /// orientation. If it does, we decode the image (which auto-rotates the
  /// pixels) and re-encode as an upright JPEG.
  ///
  /// Returns `null` if the image already has orientation == 1 (upright)
  /// or has no orientation tag, meaning no normalization is needed.
  ///
  /// This is a static function with no captured state, safe for
  /// [Isolate.run].
  static Uint8List? _normalizeBytes(Uint8List bytes) {
    // Read raw EXIF from the file bytes BEFORE full decode.
    // decodeJpgExif parses only the EXIF APP1 marker -- fast and reliable.
    final rawExif = img.decodeJpgExif(bytes);
    final hasOrientation = rawExif?.imageIfd.hasOrientation ?? false;
    final orientation =
        hasOrientation ? rawExif!.imageIfd.orientation : 1;

    if (!hasOrientation || orientation == 1) {
      return null;
    }

    // Full decode -- the image package v4 auto-bakes the EXIF orientation
    // into the pixel data and clears the orientation tag.
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw StateError('Failed to decode image for orientation normalization.');
    }

    // Re-encode as upright JPEG (no orientation tag in the output).
    return Uint8List.fromList(img.encodeJpg(decoded, quality: 95));
  }

  /// Temporary debug logger. Prints only in debug/profile mode.
  ///
  /// TODO(debug): Remove before release.
  static void debugLog(String message) {
    assert(() {
      // ignore: avoid_print
      print(message);
      return true;
    }());
  }
}
