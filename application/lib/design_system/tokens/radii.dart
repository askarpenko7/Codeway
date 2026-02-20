import 'package:flutter/material.dart';

/// Design-system border-radius tokens derived from the v6 Figma mockups.
///
/// Each getter returns a [BorderRadius] ready for use in `ClipRRect`,
/// `BoxDecoration`, `ShapeBorder`, etc.
abstract final class AppRadii {
  /// 8 dp -- thumbnails, small image containers.
  static final BorderRadius xs = BorderRadius.circular(8);

  /// 12 dp -- option tiles, snackbar, small cards.
  static final BorderRadius sm = BorderRadius.circular(12);

  /// 16 dp -- history tiles, cards, image containers.
  static final BorderRadius md = BorderRadius.circular(16);

  /// 20 dp -- bottom-sheet top corners.
  static final BorderRadius lg = BorderRadius.circular(20);

  /// 28 dp -- large rounding.
  static final BorderRadius xl = BorderRadius.circular(28);

  /// 999 dp -- fully rounded / pill shape (buttons, FAB).
  static final BorderRadius full = BorderRadius.circular(999);

  // ── Raw double values ──────────────────────────────────────────────
  // Useful when you need the raw radius value (e.g. for `Radius.circular`).

  /// 8 dp raw value.
  static const double xsValue = 8;

  /// 12 dp raw value.
  static const double smValue = 12;

  /// 16 dp raw value.
  static const double mdValue = 16;

  /// 20 dp raw value.
  static const double lgValue = 20;

  /// 28 dp raw value.
  static const double xlValue = 28;

  /// 999 dp raw value.
  static const double fullValue = 999;
}
