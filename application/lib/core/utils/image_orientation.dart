import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Utility for normalizing EXIF orientation and compressing images.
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
/// Additionally, images larger than [_maxMlKitDimension] pixels on the
/// longest side are resized down to reduce memory usage and processing
/// time for ML Kit. The original full-resolution image is preserved for
/// output compositing.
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
  /// Maximum dimension (width or height) for images fed to ML Kit.
  ///
  /// 1920 px is sufficient for accurate face detection and text recognition
  /// while keeping memory usage manageable for devices with 2 GB RAM.
  static const int _maxMlKitDimension = 1920;

  /// Returns a file path to an orientation-normalized copy of [imagePath].
  ///
  /// If the image has no EXIF orientation (or orientation == 1, meaning
  /// already upright) **and** is smaller than [_maxMlKitDimension], the
  /// original [imagePath] is returned unchanged and no extra file is created.
  ///
  /// When the image has non-trivial EXIF orientation, the pixel data is
  /// rotated to match the visual orientation. When the longest side exceeds
  /// [_maxMlKitDimension], the image is resized down to fit. Both operations
  /// can occur in the same pass.
  ///
  /// The normalized file is written to the application's cache directory
  /// (persistent across app restarts on iOS/Android, unlike the system
  /// temp directory which iOS may purge between launches). A simple
  /// filename-based cache avoids redundant decode+encode when the same
  /// image is normalized multiple times within a pipeline run.
  ///
  /// Throws [ArgumentError] if the file does not exist.
  /// Throws [StateError] if the image cannot be decoded.
  static Future<String> normalize(String imagePath) async {
    final file = File(imagePath);
    if (!await file.exists()) {
      throw ArgumentError('Image file does not exist: $imagePath');
    }

    // Use the application support directory instead of temp so that
    // normalized files survive iOS temp-directory purges between launches.
    final cacheDir = await getApplicationCacheDirectory();
    final normalizedDir = Directory(p.join(cacheDir.path, 'normalized'));
    if (!await normalizedDir.exists()) {
      await normalizedDir.create(recursive: true);
    }

    final baseName = p.basenameWithoutExtension(imagePath);
    final cachedFile = File(
      p.join(normalizedDir.path, '${baseName}_normalized.jpg'),
    );

    // Return the cached version if it already exists from an earlier
    // pipeline step (content detection -> face/document processing).
    if (await cachedFile.exists()) {
      return cachedFile.path;
    }

    final originalBytes = await file.readAsBytes();

    // Run the heavy decode + bake + compress + encode in an isolate.
    final result = await Isolate.run(
      () => _normalizeAndCompressBytes(originalBytes),
    );

    // If null, no rotation or compression was needed -- return original path.
    if (result == null) {
      return imagePath;
    }

    // Write normalized bytes to the cache file.
    await cachedFile.writeAsBytes(result);

    return cachedFile.path;
  }

  /// Clears all cached normalized/compressed files from disk.
  ///
  /// Call this when processing is complete or when the processing controller
  /// is disposed to free disk space used by intermediate files.
  static Future<void> clearCache() async {
    try {
      final cacheDir = await getApplicationCacheDirectory();
      final normalizedDir = Directory(p.join(cacheDir.path, 'normalized'));
      if (await normalizedDir.exists()) {
        await normalizedDir.delete(recursive: true);
      }
    } catch (_) {
      // Silently ignore cache cleanup errors.
    }
  }

  /// Decodes the image, applies EXIF orientation to the pixel data, resizes
  /// if the longest side exceeds [_maxMlKitDimension], and re-encodes as
  /// JPEG.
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
  /// **and** is within the size limit, meaning no processing is needed.
  ///
  /// This is a static function with no captured state, safe for
  /// [Isolate.run].
  static Uint8List? _normalizeAndCompressBytes(Uint8List bytes) {
    // Read raw EXIF from the file bytes BEFORE full decode.
    // decodeJpgExif parses only the EXIF APP1 marker -- fast and reliable.
    final rawExif = img.decodeJpgExif(bytes);
    final hasOrientation = rawExif?.imageIfd.hasOrientation ?? false;
    final orientation = hasOrientation ? rawExif!.imageIfd.orientation : 1;

    final needsRotation = hasOrientation && orientation != 1;

    // Quick-check the image dimensions to decide if compression is needed.
    // For JPEG files, we can read dimensions from the EXIF/header without
    // a full decode. For simplicity and reliability across all formats, we
    // do a full decode below (which also handles orientation baking).
    // However, if we know neither rotation nor compression is needed, we
    // can try a lightweight dimensions check first.
    if (!needsRotation) {
      // Peek at dimensions with a full decode. This is acceptable because
      // the alternative (a separate dimension-only codec) adds complexity
      // with minimal gain -- this path only triggers when there is no EXIF
      // rotation, and the decode result is reused for compression.
      final decoded = img.decodeImage(bytes);
      if (decoded == null) {
        throw StateError(
          'Failed to decode image for orientation normalization.',
        );
      }

      final longestSide = decoded.width >= decoded.height
          ? decoded.width
          : decoded.height;

      if (longestSide <= _maxMlKitDimension) {
        // Image is upright and within size limit -- no work needed.
        return null;
      }

      // Image is upright but too large -- compress only.
      final resized = _resizeToFit(decoded);
      return Uint8List.fromList(img.encodeJpg(resized, quality: 92));
    }

    // Full decode -- the image package v4 auto-bakes the EXIF orientation
    // into the pixel data and clears the orientation tag.
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw StateError('Failed to decode image for orientation normalization.');
    }

    // Check if compression is also needed after rotation.
    final longestSide = decoded.width >= decoded.height
        ? decoded.width
        : decoded.height;

    if (longestSide > _maxMlKitDimension) {
      final resized = _resizeToFit(decoded);
      return Uint8List.fromList(img.encodeJpg(resized, quality: 92));
    }

    // Re-encode as upright JPEG (no orientation tag in the output).
    return Uint8List.fromList(img.encodeJpg(decoded, quality: 95));
  }

  /// Resizes [image] so the longest side equals [_maxMlKitDimension],
  /// preserving aspect ratio.
  static img.Image _resizeToFit(img.Image image) {
    if (image.width >= image.height) {
      return img.copyResize(image, width: _maxMlKitDimension);
    } else {
      return img.copyResize(image, height: _maxMlKitDimension);
    }
  }
}
