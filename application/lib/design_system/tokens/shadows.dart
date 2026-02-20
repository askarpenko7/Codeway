import 'package:flutter/material.dart';

/// Design-system shadow tokens derived from the v6 Figma mockups.
abstract final class AppShadows {
  /// FAB shadow -- `0 6px 20px rgba(236, 100, 112, 0.4)`.
  ///
  /// Used on the floating action button.
  static const List<BoxShadow> fab = [
    BoxShadow(
      color: Color(0x66EC6470), // rgba(236, 100, 112, 0.4)
      offset: Offset(0, 6),
      blurRadius: 20,
    ),
  ];

  /// Before/After slider handle shadow -- `0 2px 8px rgba(0, 0, 0, 0.3)`.
  ///
  /// Used on the draggable handle circle of the before/after slider.
  static const List<BoxShadow> handle = [
    BoxShadow(
      color: Color(0x4D000000), // rgba(0, 0, 0, 0.3)
      offset: Offset(0, 2),
      blurRadius: 8,
    ),
  ];

  /// Toggle knob shadow -- `0 1px 4px rgba(0, 0, 0, 0.3)`.
  ///
  /// Used on the toggle switch knob in the full-screen preview.
  static const List<BoxShadow> toggleKnob = [
    BoxShadow(
      color: Color(0x4D000000), // rgba(0, 0, 0, 0.3)
      offset: Offset(0, 1),
      blurRadius: 4,
    ),
  ];

  /// Card shadow -- `0 4px 12px rgba(0, 0, 0, 0.15)`.
  ///
  /// Subtle elevation for card-like containers.
  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color(0x26000000), // rgba(0, 0, 0, 0.15)
      offset: Offset(0, 4),
      blurRadius: 12,
    ),
  ];
}
