import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Provides lazily-created directory paths for organized file storage.
///
/// All directories live under an `imageflow/` subdirectory of the platform
/// application documents directory:
///
/// ```
/// <app-documents>/
///   imageflow/
///     originals/      – source images before processing
///     processed/      – output images after processing
///     thumbnails/     – small preview images for history tiles
///     pdfs/           – generated PDF documents
/// ```
///
/// Each getter creates its directory on first access if it does not yet exist.
abstract class FilePaths {
  /// Root directory for all ImageFlow files.
  static Future<Directory> get _appRoot async {
    final appDir = await getApplicationDocumentsDirectory();
    return Directory(p.join(appDir.path, 'imageflow'));
  }

  /// Directory for original (unprocessed) source images.
  static Future<Directory> get originalsDir async {
    final dir = Directory(p.join((await _appRoot).path, 'originals'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Directory for processed output images.
  static Future<Directory> get processedDir async {
    final dir = Directory(p.join((await _appRoot).path, 'processed'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Directory for thumbnail preview images.
  static Future<Directory> get thumbnailsDir async {
    final dir = Directory(p.join((await _appRoot).path, 'thumbnails'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Directory for generated PDF documents.
  static Future<Directory> get pdfsDir async {
    final dir = Directory(p.join((await _appRoot).path, 'pdfs'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }
}
