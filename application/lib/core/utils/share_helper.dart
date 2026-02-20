import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

/// Helper for sharing files via the system share sheet.
///
/// Handles platform quirks such as the iPad popover origin requirement
/// and provides consistent error handling.
abstract class ShareHelper {
  /// Shares the file at [filePath] using the system share sheet.
  ///
  /// Returns `true` if the share was initiated successfully, `false` if an
  /// error occurred (e.g. the file does not exist).
  ///
  /// On iPad, provides a centered anchor rect so the popover has a valid
  /// origin.
  static Future<bool> shareFile(String filePath) async {
    try {
      final origin = _sharePositionOrigin();
      await Share.shareXFiles([XFile(filePath)], sharePositionOrigin: origin);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Shares multiple files using the system share sheet.
  ///
  /// Returns `true` if the share was initiated successfully.
  static Future<bool> shareFiles(List<String> filePaths) async {
    if (filePaths.isEmpty) return false;

    try {
      final xFiles = filePaths.map(XFile.new).toList();
      final origin = _sharePositionOrigin();
      await Share.shareXFiles(xFiles, sharePositionOrigin: origin);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Returns a small centered [Rect] for iPad popover placement.
  ///
  /// Uses the screen size from [Get.context] to derive a center point.
  /// Falls back to `null` if no context is available.
  static Rect? _sharePositionOrigin() {
    final context = Get.context;
    if (context == null) return null;

    final size = MediaQuery.sizeOf(context);
    return Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: 1,
      height: 1,
    );
  }
}
