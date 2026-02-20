import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/gradients.dart';
import '../tokens/shadows.dart';

/// Floating action button matching the v6 Figma FAB component.
///
/// 60px circle, gradient background, FAB shadow, "+" icon.
/// Designed to be placed in a [Stack] positioned at bottom-right.
class AppFab extends StatelessWidget {
  /// Creates the FAB.
  ///
  /// [onPressed] is called when the FAB is tapped.
  const AppFab({
    required this.onPressed,
    this.icon = const Icon(
      Icons.add_rounded,
      color: AppColors.textPrimary,
      size: 28,
    ),
    super.key,
  });

  /// Tap callback.
  final VoidCallback onPressed;

  /// Icon displayed in the centre. Defaults to a "+" icon.
  final Widget icon;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 60,
        height: 60,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppGradients.primary,
          boxShadow: AppShadows.fab,
        ),
        alignment: Alignment.center,
        child: icon,
      ),
    );
  }
}
