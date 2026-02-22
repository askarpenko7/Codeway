import 'package:flutter/material.dart';

/// Design-system color tokens derived from the v6 Figma mockups.
///
/// All values are defined as `static const` so they can be used in
/// const widget constructors and are zero-cost at runtime.
abstract final class AppColors {
  // ── Background layers ──────────────────────────────────────────────
  /// Main app background.
  static const Color background = Color(0xFF1A1A24);

  /// Card / tile surface.
  static const Color surface = Color(0xFF232432);

  /// Container surface (option tiles, track backgrounds).
  static const Color surfaceContainer = Color(0xFF28283B);

  /// Elevated container surface (snackbar, high-emphasis elements).
  static const Color surfaceContainerHigh = Color(0xFF2A2A3A);

  /// Dimmed surface (used for subtle depth differentiation).
  static const Color surfaceDim = Color(0xFF22222E);

  // ── Primary accent ─────────────────────────────────────────────────
  /// Primary brand color.
  static const Color primary = Color(0xFFEC6470);

  /// Lighter primary variant (gradient end).
  static const Color primaryLight = Color(0xFFEC6971);

  /// Darker primary variant (gradient start).
  static const Color primaryDark = Color(0xFFEB546D);

  // ── Text ───────────────────────────────────────────────────────────
  /// Primary text color (high-emphasis, headings, body).
  static const Color textPrimary = Color(0xFFFFFFFF);

  /// Secondary text color (captions, dates, muted labels).
  static const Color textSecondary = Color(0xFFA2A0B0);

  // ── Misc ───────────────────────────────────────────────────────────
  /// Divider / border color.
  static const Color divider = Color(0xFF353543);

  /// Error / destructive action color.
  static const Color error = Color(0xFFCF6679);
}
