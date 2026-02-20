import 'dart:io';

import 'package:get/get.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';

/// Controller for the Full-Screen Face Preview screen.
///
/// Manages B&W toggle state and exposes the original and processed image paths
/// received via [Get.arguments]. Also provides share and save-to-gallery
/// actions for the currently displayed image.
class PreviewController extends GetxController {
  // ---------------------------------------------------------------------------
  // Reactive state
  // ---------------------------------------------------------------------------

  /// Whether the B&W (processed) image is currently displayed.
  ///
  /// `false` shows the original image; `true` shows the processed (B&W) image.
  final RxBool isBwEnabled = false.obs;

  /// The zoom scale reported by [InteractiveViewer].
  ///
  /// Defaults to `1.0` (no zoom). Values above `1.0` trigger the zoom
  /// indicator pill overlay.
  final RxDouble zoomScale = 1.0.obs;

  /// Whether the user is currently performing a zoom gesture.
  ///
  /// Used to show/hide the zoom indicator pill and dim overlays.
  final RxBool isZooming = false.obs;

  // ---------------------------------------------------------------------------
  // Image paths (set once from route arguments)
  // ---------------------------------------------------------------------------

  /// Path to the original (color) image file.
  late final String inputPath;

  /// Path to the processed (B&W) image file.
  late final String outputPath;

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  @override
  void onInit() {
    super.onInit();
    _loadFromArguments();
  }

  void _loadFromArguments() {
    final args = Get.arguments as Map<String, dynamic>?;
    inputPath = args?['inputPath'] as String? ?? '';
    outputPath = args?['outputPath'] as String? ?? '';
  }

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------

  /// Toggles between the original and processed (B&W) image.
  void toggleBw() {
    isBwEnabled.value = !isBwEnabled.value;
  }

  /// Returns the path of the currently displayed image based on B&W toggle.
  String get currentImagePath => isBwEnabled.value ? outputPath : inputPath;

  /// Shares the currently displayed image using the system share sheet.
  Future<void> shareImage() async {
    final path = currentImagePath;
    if (path.isEmpty || !await File(path).exists()) return;

    await Share.shareXFiles([XFile(path)]);
  }

  /// Saves the currently displayed image to the device photo gallery.
  ///
  /// Returns `true` if the save was successful.
  Future<bool> saveToGallery() async {
    final path = currentImagePath;
    if (path.isEmpty || !await File(path).exists()) return false;

    try {
      await Gal.putImage(path);
      return true;
    } catch (_) {
      return false;
    }
  }
}
