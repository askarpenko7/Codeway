import 'dart:io';

import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:application/core/utils/share_helper.dart';
import 'package:application/design_system/widgets/widgets.dart';

/// Controller for the Text Viewer screen.
///
/// Receives the extracted text as a [String] via [Get.arguments]. Provides
/// methods for copying, sharing, and saving the text.
class TextViewerController extends GetxController {
  // ---------------------------------------------------------------------------
  // State
  // ---------------------------------------------------------------------------

  /// The extracted text to display.
  late final String text;

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  @override
  void onInit() {
    super.onInit();
    text = Get.arguments as String? ?? '';
  }

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------

  /// Copies the text to the system clipboard and shows a confirmation snackbar.
  Future<void> copyText() async {
    if (text.isEmpty) return;

    await Clipboard.setData(ClipboardData(text: text));

    final ctx = Get.context;
    if (ctx != null && ctx.mounted) {
      showAppSnackbar(ctx, 'Text copied to clipboard');
    }
  }

  /// Creates a temporary `.txt` file and shares it via the system share sheet.
  Future<void> shareText() async {
    if (text.isEmpty) return;

    try {
      final tempDir = await getTemporaryDirectory();
      final file = File(p.join(tempDir.path, 'extracted_text.txt'));
      await file.writeAsString(text, flush: true);
      await ShareHelper.shareFile(file.path);
    } catch (_) {
      // Silently fail -- share sheet may have been dismissed.
    }
  }

  /// Saves the text as a `.txt` file to the app's document storage directory
  /// and shows a confirmation snackbar.
  Future<void> saveText() async {
    if (text.isEmpty) return;

    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final imageflowDir = Directory(
        p.join(docsDir.path, 'imageflow', 'texts'),
      );
      if (!await imageflowDir.exists()) {
        await imageflowDir.create(recursive: true);
      }

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final file = File(p.join(imageflowDir.path, 'extracted_$timestamp.txt'));
      await file.writeAsString(text, flush: true);

      final ctx = Get.context;
      if (ctx != null && ctx.mounted) {
        showAppSnackbar(ctx, 'Text saved to device');
      }
    } catch (_) {
      final ctx = Get.context;
      if (ctx != null && ctx.mounted) {
        showAppSnackbar(ctx, 'Failed to save text');
      }
    }
  }
}
