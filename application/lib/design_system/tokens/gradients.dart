import 'package:flutter/painting.dart';

import 'colors.dart';

/// Design-system gradient tokens derived from the v6 Figma mockups.
abstract final class AppGradients {
  /// Primary accent gradient -- 135 deg from [AppColors.primaryDark] to
  /// [AppColors.primaryLight].
  ///
  /// Used for primary buttons, FAB background, progress-bar fill.
  static const LinearGradient primary = LinearGradient(
    begin: Alignment(-1, -1), // top-left  (≈ 135 deg start)
    end: Alignment(1, 1), // bottom-right (≈ 135 deg end)
    colors: [AppColors.primaryDark, AppColors.primaryLight],
  );

  /// Vertical variant of the primary gradient (180 deg, top-to-bottom).
  ///
  /// Used when a vertical gradient is needed (e.g. vertical progress bars).
  static const LinearGradient primaryVertical = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.primaryDark, AppColors.primaryLight],
  );

  /// Camera bottom-bar overlay gradient (transparent -> near-black).
  static const LinearGradient cameraBottomOverlay = LinearGradient(
    begin: Alignment.bottomCenter,
    end: Alignment.topCenter,
    colors: [
      Color(0xF20A0A10), // rgba(10,10,16,0.95)
      Color(0x990A0A10), // rgba(10,10,16,0.6)
      Color(0x000A0A10), // transparent
    ],
  );

  /// Preview top-bar overlay gradient (near-black -> transparent).
  static const LinearGradient previewTopOverlay = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xCC0A0A10), // rgba(10,10,16,0.8)
      Color(0x000A0A10), // transparent
    ],
  );

  /// Preview bottom-bar overlay gradient (near-black -> transparent).
  static const LinearGradient previewBottomOverlay = LinearGradient(
    begin: Alignment.bottomCenter,
    end: Alignment.topCenter,
    colors: [
      Color(0xE60A0A10), // rgba(10,10,16,0.9)
      Color(0x800A0A10), // rgba(10,10,16,0.5)
      Color(0x000A0A10), // transparent
    ],
  );
}
