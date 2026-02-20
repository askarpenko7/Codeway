import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../design_system/tokens/colors.dart';
import '../design_system/tokens/typography.dart';

/// Application theme built from the v6 Figma design-system tokens.
///
/// Only a dark variant is provided because the ImageFlow UI is designed
/// exclusively for a dark colour scheme.
abstract class AppTheme {
  /// Dark theme matching the v6 Figma mockups.
  ///
  /// Key characteristics:
  /// - Scaffold background: `#1A1A24` ([AppColors.background])
  /// - Primary accent: `#EC6470` ([AppColors.primary])
  /// - Material 3 enabled
  /// - Typography derived from [AppTypography] tokens
  static ThemeData get dark {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.dark,
        ).copyWith(
          // Override seed-generated values with exact Figma tokens.
          primary: AppColors.primary,
          onPrimary: AppColors.textPrimary,
          secondary: AppColors.primaryLight,
          surface: AppColors.surface,
          onSurface: AppColors.textPrimary,
          onSurfaceVariant: AppColors.textSecondary,
          error: AppColors.error,
          onError: AppColors.textPrimary,
          outline: AppColors.divider,
          outlineVariant: AppColors.divider,
          surfaceContainerHighest: AppColors.surfaceContainerHigh,
          surfaceContainerHigh: AppColors.surfaceContainerHigh,
          surfaceContainer: AppColors.surfaceContainer,
          surfaceContainerLow: AppColors.surface,
          surfaceDim: AppColors.surfaceDim,
        );

    final textTheme = _buildTextTheme();

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      textTheme: textTheme,

      // ── App bar ───────────────────────────────────────────────────────
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppTypography.pageTitle,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),

      // ── Cards ─────────────────────────────────────────────────────────
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),

      // ── Dividers ──────────────────────────────────────────────────────
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 1,
      ),

      // ── Bottom sheet ──────────────────────────────────────────────────
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: Colors.black54,
      ),

      // ── Snackbar ──────────────────────────────────────────────────────
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceContainerHigh,
        contentTextStyle: AppTypography.snackbar,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),

      // ── Icon ──────────────────────────────────────────────────────────
      iconTheme: const IconThemeData(color: AppColors.textPrimary, size: 24),

      // ── Splash / ink ──────────────────────────────────────────────────
      splashColor: AppColors.primary.withValues(alpha: 0.12),
      highlightColor: AppColors.primary.withValues(alpha: 0.08),
    );
  }

  /// Build a [TextTheme] from [AppTypography] tokens.
  ///
  /// The Material 3 semantic slots are mapped to the closest Figma styles:
  /// - `headlineSmall`  -> page title (22/w700)
  /// - `titleLarge`     -> sheet title (18/w600)
  /// - `titleMedium`    -> button label (16/w600)
  /// - `titleSmall`     -> tile title (14/w500)
  /// - `bodyLarge`      -> body (14/w400)
  /// - `bodyMedium`     -> caption (13/w400)
  /// - `bodySmall`      -> tile date (12/w400)
  /// - `labelLarge`     -> button label (16/w600)
  /// - `labelMedium`    -> section caption (12/w500)
  /// - `labelSmall`     -> small label (11/w500)
  static TextTheme _buildTextTheme() {
    return const TextTheme(
      headlineSmall: AppTypography.pageTitle,
      titleLarge: AppTypography.sheetTitle,
      titleMedium: AppTypography.buttonLabel,
      titleSmall: AppTypography.tileTitle,
      bodyLarge: AppTypography.body,
      bodyMedium: AppTypography.caption,
      bodySmall: AppTypography.tileDate,
      labelLarge: AppTypography.buttonLabel,
      labelMedium: AppTypography.sectionCaption,
      labelSmall: AppTypography.smallLabel,
    );
  }
}
