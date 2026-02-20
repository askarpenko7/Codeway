import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/radii.dart';
import '../tokens/typography.dart';

/// Full-width outlined secondary button matching the v6 Figma "Secondary"
/// button, with an optional danger variant.
///
/// 52px height, transparent background, 1.5px border, fully rounded corners.
class AppSecondaryButton extends StatelessWidget {
  /// Creates a secondary button.
  ///
  /// Set [isDanger] to `true` for the destructive / error variant which uses
  /// error-coloured border and text.
  const AppSecondaryButton({
    required this.label,
    this.onPressed,
    this.isDanger = false,
    super.key,
  });

  /// Button text.
  final String label;

  /// Tap callback. When `null` the button is disabled.
  final VoidCallback? onPressed;

  /// When `true`, uses error colour for border and text.
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    final borderColor = isDanger
        ? AppColors.error.withValues(alpha: 0.3)
        : AppColors.divider;

    final textColor = isDanger ? AppColors.error : AppColors.textPrimary;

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
            color: Colors.transparent,
            borderRadius: AppRadii.full,
            border: Border.all(color: borderColor, width: 1.5),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: AppTypography.buttonLabel.copyWith(color: textColor),
          ),
        ),
      ),
    );
  }
}
