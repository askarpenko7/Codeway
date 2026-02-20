import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/radii.dart';

/// PDF badge matching the v6 Figma "PDF Badge" component.
///
/// 100x100px container with translucent primary background,
/// 1.5px primary-40% border, rounded-md, centered PDF icon child.
class AppPdfBadge extends StatelessWidget {
  /// Creates a PDF badge.
  ///
  /// [child] is the centered icon or widget. When omitted, a default
  /// PDF file icon is rendered.
  const AppPdfBadge({
    this.child,
    super.key,
  });

  /// The centered content. Defaults to a styled file icon.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.10),
        borderRadius: AppRadii.md,
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.4),
          width: 1.5,
        ),
      ),
      alignment: Alignment.center,
      child: child ??
          const Icon(
            Icons.picture_as_pdf_rounded,
            color: AppColors.primary,
            size: 36,
          ),
    );
  }
}
