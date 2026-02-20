import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import 'package:application/core/utils/file_paths.dart';

/// Service responsible for saving and deleting files in the organized
/// ImageFlow directory structure.
///
/// Each `save*` method writes a file to the appropriate subdirectory
/// (originals, processed, thumbnails, or pdfs) and returns the absolute
/// path of the newly created file.
///
/// File names are guaranteed unique by prepending a UUID v4 prefix. The
/// original file extension is preserved when copying source files.
class FileStorageService {
  /// Shared UUID generator used to create unique file names.
  static const _uuid = Uuid();

  // ---------------------------------------------------------------------------
  // Save methods
  // ---------------------------------------------------------------------------

  /// Copies the source image at [sourcePath] into the originals directory.
  ///
  /// Returns the absolute path of the saved copy.
  Future<String> saveOriginal(String sourcePath) async {
    final dir = await FilePaths.originalsDir;
    final extension = p.extension(sourcePath);
    final fileName = '${_uuid.v4()}$extension';
    final destination = File(p.join(dir.path, fileName));
    await File(sourcePath).copy(destination.path);
    return destination.path;
  }

  /// Writes [bytes] as a processed image file with the given [filename].
  ///
  /// Returns the absolute path of the saved file.
  Future<String> saveProcessed(Uint8List bytes, String filename) async {
    final dir = await FilePaths.processedDir;
    final destination = File(p.join(dir.path, filename));
    await destination.writeAsBytes(bytes, flush: true);
    return destination.path;
  }

  /// Writes [bytes] as a PDF file with the given [filename].
  ///
  /// Returns the absolute path of the saved file.
  Future<String> savePdf(Uint8List bytes, String filename) async {
    final dir = await FilePaths.pdfsDir;
    final destination = File(p.join(dir.path, filename));
    await destination.writeAsBytes(bytes, flush: true);
    return destination.path;
  }

  /// Writes [bytes] as a thumbnail image with the given [filename].
  ///
  /// Returns the absolute path of the saved file.
  Future<String> saveThumbnail(Uint8List bytes, String filename) async {
    final dir = await FilePaths.thumbnailsDir;
    final destination = File(p.join(dir.path, filename));
    await destination.writeAsBytes(bytes, flush: true);
    return destination.path;
  }

  // ---------------------------------------------------------------------------
  // Delete
  // ---------------------------------------------------------------------------

  /// Removes every file whose absolute path is listed in [paths].
  ///
  /// Non-existent paths are silently skipped so that callers do not need to
  /// check existence beforehand.
  Future<void> deleteFiles(List<String> paths) async {
    for (final path in paths) {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    }
  }
}
