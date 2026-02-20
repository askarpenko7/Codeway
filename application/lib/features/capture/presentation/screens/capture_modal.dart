import 'package:flutter/material.dart';

import 'package:application/design_system/tokens/tokens.dart';
import 'package:application/design_system/widgets/widgets.dart';

/// Content widget for the capture source bottom sheet.
///
/// Displays "Choose Source" title with Camera and Gallery option tiles
/// matching the v6 Figma "2. Capture Modal" design.
///
/// This widget is meant to be passed as the `child` of [showAppBottomSheet].
/// The caller provides [onCameraTap] and [onGalleryTap] callbacks to handle
/// navigation.
class CaptureModal extends StatelessWidget {
  /// Creates a capture modal content widget.
  const CaptureModal({
    required this.onCameraTap,
    required this.onGalleryTap,
    super.key,
  });

  /// Called when the Camera option tile is tapped.
  final VoidCallback onCameraTap;

  /// Called when the Gallery option tile is tapped.
  final VoidCallback onGalleryTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Choose Source', style: AppTypography.sheetTitle),
        const SizedBox(height: AppSpacing.md),
        AppOptionTile(
          icon: const Icon(
            Icons.camera_alt_outlined,
            color: AppColors.textPrimary,
            size: 24,
          ),
          label: 'Camera',
          onTap: onCameraTap,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppOptionTile(
          icon: const Icon(
            Icons.image_outlined,
            color: AppColors.textPrimary,
            size: 24,
          ),
          label: 'Gallery',
          onTap: onGalleryTap,
        ),
      ],
    );
  }
}
