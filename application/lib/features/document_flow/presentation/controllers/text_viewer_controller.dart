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
/// methods for copying and saving the text.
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

  /// Saves the text as a `.txt` file and presents the system share sheet so
  /// the user can choose to save to Files, Downloads, or another location.
  ///
  /// Uses a timestamped filename to avoid overwriting previous exports.
  Future<void> saveText() async {
    if (text.isEmpty) return;

    try {
      final tempDir = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final file = File(p.join(tempDir.path, 'extracted_$timestamp.txt'));
      await file.writeAsString(text, flush: true);
      await ShareHelper.shareFile(file.path);
    } catch (_) {
      final ctx = Get.context;
      if (ctx != null && ctx.mounted) {
        showAppSnackbar(ctx, 'Failed to save text');
      }
    }
  }
}
