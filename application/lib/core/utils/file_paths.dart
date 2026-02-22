import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;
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
///
/// **Important:** Call [init] once at app startup before using any other
/// method. This caches the application documents directory path which is
/// needed to convert between absolute and relative paths. On iOS the absolute
/// sandbox path can change between app launches (the container UUID is
/// rotated), so storing absolute paths persistently is unreliable. Use
/// [toRelative] before persisting a path and [toAbsolute] when reading
/// one back.
abstract class FilePaths {
  /// Cached absolute path to `<app-documents>/imageflow/`.
  ///
  /// Set once during [init]. All relative paths stored in the database
  /// are relative to **the parent of this directory** (i.e. relative to
  /// the application documents directory).
  static String? _appRootPath;

  /// The subdirectory name under the application documents directory.
  static const String _rootDirName = 'imageflow';

  // ---------------------------------------------------------------------------
  // Initialisation
  // ---------------------------------------------------------------------------

  /// Initialises [FilePaths] by resolving and caching the application
  /// documents directory.
  ///
  /// **Must be called once** during app startup (in `main()`) before any
  /// other [FilePaths] API is used.
  static Future<void> init() async {
    final appDir = await getApplicationDocumentsDirectory();
    _appRootPath = p.join(appDir.path, _rootDirName);
  }

  /// Sets the root path directly for testing without platform dependencies.
  ///
  /// [rootPath] should be the full path to the `imageflow/` directory
  /// (e.g. `/fake/docs/imageflow`).
  @visibleForTesting
  static void setTestRootPath(String rootPath) {
    _appRootPath = rootPath;
  }

  // ---------------------------------------------------------------------------
  // Path conversion
  // ---------------------------------------------------------------------------

  /// Converts an absolute file path into a path relative to the application
  /// documents directory.
  ///
  /// Only paths that fall under `<app-documents>/` are converted; all other
  /// paths (e.g. temp or cache files) are returned unchanged. This makes it
  /// safe to call on any path.
  ///
  /// Example: `/var/.../Documents/imageflow/originals/abc.jpg`
  ///       -> `imageflow/originals/abc.jpg`
  static String toRelative(String absolutePath) {
    final docsDir = _docsDir;
    if (docsDir != null && absolutePath.startsWith(docsDir)) {
      // Strip the documents directory prefix (plus trailing separator).
      final relative = absolutePath.substring(docsDir.length);
      // Remove leading separator if present.
      if (relative.startsWith(Platform.pathSeparator)) {
        return relative.substring(1);
      }
      return relative;
    }
    // Not under the documents directory -- return as-is.
    return absolutePath;
  }

  /// Converts a relative path (as stored in the database) back to an
  /// absolute path using the current application documents directory.
  ///
  /// If the path is already absolute it is returned unchanged, which
  /// provides backwards compatibility with any pre-existing database
  /// records that stored absolute paths.
  static String toAbsolute(String storedPath) {
    // Already absolute -- return as-is (backwards compat).
    if (p.isAbsolute(storedPath)) {
      // Check if the absolute path is stale (different sandbox UUID).
      // If the file doesn't exist but contains '/imageflow/' then try
      // to reconstruct with current documents dir.
      if (!File(storedPath).existsSync() &&
          storedPath.contains('/$_rootDirName/')) {
        final idx = storedPath.indexOf('/$_rootDirName/');
        final relative = storedPath.substring(
          idx + 1,
        ); // e.g. "imageflow/originals/abc.jpg"
        final reconstructed = p.join(_docsDir!, relative);
        return reconstructed;
      }
      return storedPath;
    }
    final docsDir = _docsDir;
    if (docsDir == null) {
      throw StateError(
        'FilePaths.init() has not been called. '
        'Cannot convert relative path to absolute.',
      );
    }
    return p.join(docsDir, storedPath);
  }

  /// The application documents directory path, derived from [_appRootPath].
  ///
  /// Returns `null` if [init] has not been called.
  static String? get _docsDir {
    if (_appRootPath == null) return null;
    return p.dirname(_appRootPath!);
  }

  // ---------------------------------------------------------------------------
  // Directory getters
  // ---------------------------------------------------------------------------

  /// Root directory for all ImageFlow files.
  static Future<Directory> get _appRoot async {
    if (_appRootPath == null) await init();
    return Directory(_appRootPath!);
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
