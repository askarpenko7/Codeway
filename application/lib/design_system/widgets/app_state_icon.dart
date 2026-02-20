import 'package:flutter/material.dart';

import '../tokens/colors.dart';

/// Variant type for [AppStateIcon].
enum AppStateIconVariant {
  /// Muted / neutral state -- surface background.
  muted,

  /// Error state -- translucent error-colour background.
  error,
}

/// 80px circle state icon matching the v6 Figma "Muted State" and
/// "Error State" components.
///
/// Use [AppStateIcon.muted] or [AppStateIcon.error] named constructors
/// for convenience.
class AppStateIcon extends StatelessWidget {
  /// Creates a state icon with an explicit [variant].
  const AppStateIcon({
    required this.variant,
    required this.child,
    super.key,
  });

  /// Muted / neutral variant.
  const AppStateIcon.muted({
    required this.child,
    super.key,
  }) : variant = AppStateIconVariant.muted;

  /// Error variant.
  const AppStateIcon.error({
    required this.child,
    super.key,
  }) : variant = AppStateIconVariant.error;

  /// The visual variant (muted or error).
  final AppStateIconVariant variant;

  /// The icon or SVG child centered inside the circle.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bgColor = switch (variant) {
      AppStateIconVariant.muted => AppColors.surface,
      AppStateIconVariant.error => const Color(0x1FCF6679), // rgba(207,102,121,0.12)
    };

    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bgColor,
      ),
      alignment: Alignment.center,
      child: child,
    );
  }
}
