import 'package:flutter/widgets.dart';

/// Manages Flutter's in-memory image cache to prevent out-of-memory crashes
/// on devices with limited RAM (e.g. 2 GB).
///
/// Configures conservative cache size limits at startup and provides a
/// [MemoryPressureObserver] that listens for system low-memory warnings
/// to proactively evict cached images before the OS kills the app.
///
/// Usage:
/// ```dart
/// // In main.dart, after WidgetsFlutterBinding.ensureInitialized():
/// ImageCacheManager.configure();
/// WidgetsBinding.instance.addObserver(MemoryPressureObserver());
/// ```
///
/// The manager is designed as a static utility (no instance state) matching
/// the project convention for utility classes (`abstract final class`).
abstract final class ImageCacheManager {
  /// Maximum number of images to keep in the cache.
  ///
  /// The default Flutter cache holds 1000 images which is excessive for an
  /// image processing app that works with large photos. Limiting to 50
  /// keeps memory usage predictable.
  static const int _maxImages = 50;

  /// Maximum total size of cached images in bytes (100 MB).
  ///
  /// Flutter's default is 100 MB which is reasonable, but we explicitly
  /// set it to be defensive. On a 2 GB device with ~1 GB available to
  /// apps, 100 MB for image cache leaves plenty of room for ML Kit and
  /// isolate work.
  static const int _maxSizeBytes = 100 * 1024 * 1024;

  /// Configures the Flutter image cache with conservative limits.
  ///
  /// Call once during app initialization, after
  /// `WidgetsFlutterBinding.ensureInitialized()`.
  static void configure() {
    final imageCache = PaintingBinding.instance.imageCache;
    imageCache.maximumSize = _maxImages;
    imageCache.maximumSizeBytes = _maxSizeBytes;
  }

  /// Clears the entire image cache.
  ///
  /// Call this when navigating away from image-heavy screens or when
  /// the system reports memory pressure.
  static void clearCache() {
    final imageCache = PaintingBinding.instance.imageCache;
    imageCache.clear();
    imageCache.clearLiveImages();
  }
}

/// A [WidgetsBindingObserver] that responds to system memory pressure by
/// clearing the image cache.
///
/// Register this observer in the app's root widget or in `main.dart`:
/// ```dart
/// WidgetsBinding.instance.addObserver(MemoryPressureObserver());
/// ```
class MemoryPressureObserver extends WidgetsBindingObserver {
  @override
  void didHaveMemoryPressure() {
    // Clear the image cache to free memory when the system is under pressure.
    ImageCacheManager.clearCache();
  }
}
