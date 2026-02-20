import 'package:flutter/material.dart';

import 'colors.dart';

/// Design-system text styles derived from the v6 Figma mockups.
///
/// Font family defaults to SF Pro Display on Apple platforms
/// and falls back to the system default on Android.
///
/// All styles use [AppColors.textPrimary] unless noted otherwise.
abstract final class AppTypography {
  static const String _fontFamily = '.SF Pro Display';

  // ── Headings ───────────────────────────────────────────────────────

  /// Page title -- 22px / bold (w700).
  /// Used for top-bar titles, processing title, result titles.
  static const TextStyle pageTitle = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 1.25,
    color: AppColors.textPrimary,
  );

  /// Sheet title -- 18px / semi-bold (w600).
  /// Used for bottom-sheet headings, dialog titles.
  static const TextStyle sheetTitle = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  // ── Body / content ─────────────────────────────────────────────────

  /// Body text -- 14px / regular (w400).
  /// Used for descriptions, paragraphs.
  static const TextStyle body = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: AppColors.textPrimary,
  );

  /// Button label -- 16px / semi-bold (w600).
  /// Used for primary, secondary, and text buttons.
  static const TextStyle buttonLabel = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  /// Option tile label -- 16px / medium (w500).
  /// Used for capture modal option labels.
  static const TextStyle optionLabel = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );

  // ── Tiles ──────────────────────────────────────────────────────────

  /// Tile title -- 14px / medium (w500).
  /// Used for history tile titles.
  static const TextStyle tileTitle = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );

  /// Tile date -- 12px / regular (w400), secondary color.
  /// Used for history tile date labels.
  static const TextStyle tileDate = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  // ── Captions & small labels ────────────────────────────────────────

  /// Caption -- 13px / regular (w400), secondary color.
  /// Used for processing step labels, date labels on result screens.
  static const TextStyle caption = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  /// Section caption -- 12px / medium (w500).
  /// Used for screen labels, section headers.
  static const TextStyle sectionCaption = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );

  /// Small label -- 11px / medium (w500), secondary color.
  /// Used for action-bar labels ("Share", "Save", "Delete").
  static const TextStyle smallLabel = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
  );

  // ── Special purpose ────────────────────────────────────────────────

  /// Snackbar text -- 14px / medium (w500).
  /// Used for snackbar messages.
  static const TextStyle snackbar = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );

  /// Delete sheet description -- 14px / regular (w400), secondary color.
  /// Used for confirmation dialog body text.
  static const TextStyle sheetBody = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: AppColors.textSecondary,
  );

  /// Text button label -- 15px / semi-bold (w600), secondary color.
  /// Used for text-only buttons ("Cancel", "Go Home").
  static const TextStyle textButton = TextStyle(
    fontFamily: _fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: AppColors.textSecondary,
  );
}
