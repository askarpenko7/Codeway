import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/radii.dart';
import '../tokens/spacing.dart';
import '../tokens/typography.dart';

/// Option tile matching the v6 Figma "Option Tile" component.
///
/// Row with 36x36 icon box, 16px/500 label text.
/// SurfaceContainer background with rounded-sm corners.
class AppOptionTile extends StatelessWidget {
  /// Creates an option tile.
  const AppOptionTile({
    required this.icon,
    required this.label,
    this.onTap,
    super.key,
  });

  /// Icon displayed in the 36x36 box.
  final Widget icon;

  /// Label text displayed next to the icon.
  final String label;

  /// Called when the tile is tapped.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 14,
        ),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainer,
          borderRadius: AppRadii.sm,
        ),
        child: Row(
          children: [
            SizedBox(
              width: 36,
              height: 36,
              child: Center(child: icon),
            ),
            const SizedBox(width: AppSpacing.md),
            Text(label, style: AppTypography.optionLabel),
          ],
        ),
      ),
    );
  }
}
