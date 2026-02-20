import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/radii.dart';
import '../tokens/spacing.dart';

/// Shows a modal bottom sheet styled to match the v6 Figma bottom sheet.
///
/// Features:
/// - Handle bar (36x4px, divider colour)
/// - Rounded-lg top corners
/// - Surface background
/// - 24px horizontal / 48px bottom padding
///
/// Returns the value produced by the sheet (if any).
Future<T?> showAppBottomSheet<T>(
  BuildContext context, {
  required Widget child,
  bool isDismissible = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isDismissible: isDismissible,
    enableDrag: isDismissible,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    barrierColor: Colors.black54,
    sheetAnimationStyle: AnimationStyle(
      duration: const Duration(milliseconds: 400),
      reverseDuration: const Duration(milliseconds: 250),
    ),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(AppRadii.lgValue),
        topRight: Radius.circular(AppRadii.lgValue),
      ),
    ),
    builder: (_) => _AppBottomSheetContent(child: child),
  );
}

class _AppBottomSheetContent extends StatelessWidget {
  const _AppBottomSheetContent({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        bottom: AppSpacing.xxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: AppSpacing.lg),
          // Handle bar
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.divider,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}
