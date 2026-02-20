import 'package:flutter/material.dart';

import '../tokens/gradients.dart';
import '../tokens/radii.dart';
import '../tokens/typography.dart';

/// Full-width gradient primary button matching the v6 Figma "Primary" button.
///
/// 52px height, gradient background, fully rounded corners, 16px/600 white text.
class AppPrimaryButton extends StatelessWidget {
  /// Creates a primary button.
  ///
  /// [label] is the button text.
  /// [onPressed] is called when the button is tapped. When null the button
  /// appears visually disabled (reduced opacity).
  const AppPrimaryButton({
    required this.label,
    this.onPressed,
    super.key,
  });

  /// Button text.
  final String label;

  /// Tap callback. When `null` the button is disabled.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;

    return GestureDetector(
      onTap: onPressed,
      child: AnimatedOpacity(
        opacity: enabled ? 1.0 : 0.5,
        duration: const Duration(milliseconds: 150),
        child: Container(
          height: 52,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: AppGradients.primary,
            borderRadius: AppRadii.full,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: AppTypography.buttonLabel,
          ),
        ),
      ),
    );
  }
}
