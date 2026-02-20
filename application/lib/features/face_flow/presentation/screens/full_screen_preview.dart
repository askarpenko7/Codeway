import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:application/design_system/tokens/tokens.dart';
import 'package:application/design_system/widgets/widgets.dart';
import 'package:application/features/face_flow/presentation/controllers/preview_controller.dart';

/// Full-screen face preview with pinch-to-zoom and B&W toggle.
///
/// Matches the v6 Figma "Full-Screen Preview" design:
/// - Dark background (#0A0A10)
/// - [InteractiveViewer] for pinch-to-zoom
/// - Top overlay bar with back button (left), share + save icons (right)
/// - Bottom overlay bar with "B&W Filter" toggle switch
/// - Zoom level indicator pill shown during zoom gestures
///
/// The B&W toggle swaps between the original (color) and processed (B&W)
/// images. When zoomed in, overlays fade to 30% opacity.
class FullScreenPreviewScreen extends GetView<PreviewController> {
  const FullScreenPreviewScreen({super.key});

  /// Dark background color matching the v6 Figma preview screens.
  static const Color _backgroundColor = Color(0xFF0A0A10);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      body: Obx(() {
        // Show error state when the image file is missing.
        if (controller.hasError.value) {
          return _ErrorState(onGoBack: () => Get.back());
        }

        return Stack(
          fit: StackFit.expand,
          children: [
            // Image with pinch-to-zoom
            _ZoomableImage(controller: controller),

            // Top overlay (back, share, save) -- opacity driven by zoom state
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Obx(
                () => AnimatedOpacity(
                  opacity: controller.isZooming.value ? 0.3 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  child: _TopOverlay(
                    onBack: () => Get.back(),
                    onShare: controller.shareImage,
                    onSave: () => _handleSave(context),
                  ),
                ),
              ),
            ),

            // Bottom overlay (B&W toggle) -- hidden when viewing from history
            if (!controller.hideToggle)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Obx(
                  () => AnimatedOpacity(
                    opacity: controller.isZooming.value ? 0.3 : 1.0,
                    duration: const Duration(milliseconds: 200),
                    child: _BottomOverlay(
                      isBwEnabled: controller.isBwEnabled.value,
                      onToggle: controller.toggleBw,
                    ),
                  ),
                ),
              ),

            // Zoom indicator pill
            Positioned(
              bottom: 120,
              left: 0,
              right: 0,
              child: Obx(() {
                if (!controller.isZooming.value) {
                  return const SizedBox.shrink();
                }
                return Center(
                  child: _ZoomIndicatorPill(scale: controller.zoomScale.value),
                );
              }),
            ),
          ],
        );
      }),
    );
  }

  Future<void> _handleSave(BuildContext context) async {
    final success = await controller.saveToGallery();
    if (context.mounted) {
      showAppSnackbar(
        context,
        success ? 'Saved to gallery' : 'Failed to save to gallery',
      );
    }
  }
}

// =============================================================================
// Private sub-widgets
// =============================================================================

/// Error state shown when the image file does not exist.
class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onGoBack});

  final VoidCallback onGoBack;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppStateIcon.error(
                child: Icon(
                  Icons.broken_image_outlined,
                  color: AppColors.error,
                  size: 36,
                ),
              ),
              const SizedBox(height: 16),
              const Text('Image not found', style: AppTypography.sheetTitle),
              const SizedBox(height: 6),
              const Text(
                'The image file may have been deleted.',
                style: AppTypography.sheetBody,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 220),
                child: AppPrimaryButton(label: 'Go Back', onPressed: onGoBack),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Displays the image inside an [InteractiveViewer] for pinch-to-zoom.
///
/// Reports zoom scale changes back to the controller to show/hide the zoom
/// indicator and dim overlays.
class _ZoomableImage extends StatefulWidget {
  const _ZoomableImage({required this.controller});

  final PreviewController controller;

  @override
  State<_ZoomableImage> createState() => _ZoomableImageState();
}

class _ZoomableImageState extends State<_ZoomableImage> {
  final TransformationController _transformController =
      TransformationController();

  @override
  void initState() {
    super.initState();
    _transformController.addListener(_onTransformChanged);
  }

  @override
  void dispose() {
    _transformController.removeListener(_onTransformChanged);
    _transformController.dispose();
    super.dispose();
  }

  void _onTransformChanged() {
    final scale = _transformController.value.getMaxScaleOnAxis();
    widget.controller.zoomScale.value = scale;
    widget.controller.isZooming.value = scale > 1.05;
  }

  @override
  Widget build(BuildContext context) {
    return InteractiveViewer(
      transformationController: _transformController,
      minScale: 1.0,
      maxScale: 5.0,
      // When hideToggle is true, the image path is static (no B&W toggle),
      // so we must not wrap in Obx (no reactive variable would be read,
      // which triggers a GetX "improper use" warning). When hideToggle is
      // false, we need Obx to react to isBwEnabled changes.
      child: widget.controller.hideToggle
          ? _buildImage(widget.controller.currentImagePath)
          : Obx(() => _buildImage(widget.controller.currentImagePath)),
    );
  }

  Widget _buildImage(String path) {
    if (path.isEmpty) {
      return const Center(
        child: Icon(
          Icons.image_not_supported_outlined,
          color: AppColors.textSecondary,
          size: 48,
        ),
      );
    }

    return Center(
      child: Image.file(
        File(path),
        fit: BoxFit.contain,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, _, _) => const Icon(
          Icons.broken_image_outlined,
          color: AppColors.textSecondary,
          size: 48,
        ),
      ),
    );
  }
}

/// Top overlay bar with gradient background.
///
/// Contains a back button on the left and share + save icon buttons on the
/// right, matching the v6 Figma preview-top-bar.
class _TopOverlay extends StatelessWidget {
  const _TopOverlay({
    required this.onBack,
    required this.onShare,
    required this.onSave,
  });

  final VoidCallback onBack;
  final VoidCallback onShare;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Container(
      padding: EdgeInsets.only(
        top: topPadding + AppSpacing.sm,
        left: AppSpacing.mlg,
        right: AppSpacing.mlg,
        bottom: AppSpacing.lg,
      ),
      decoration: const BoxDecoration(gradient: AppGradients.previewTopOverlay),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Back button
          _IconButton(
            onTap: onBack,
            child: const Icon(
              Icons.chevron_left_rounded,
              color: AppColors.textPrimary,
              size: 24,
            ),
          ),

          // Share + Save buttons
          Row(
            children: [
              _IconButton(
                onTap: onShare,
                child: const Icon(
                  Icons.share_outlined,
                  color: AppColors.textPrimary,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              _IconButton(
                onTap: onSave,
                child: const Icon(
                  Icons.download_outlined,
                  color: AppColors.textPrimary,
                  size: 18,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Bottom overlay bar with gradient background and B&W toggle row.
///
/// Matches the v6 Figma preview-bottom-bar: gradient from near-black to
/// transparent, centered toggle row with label and custom switch.
class _BottomOverlay extends StatelessWidget {
  const _BottomOverlay({required this.isBwEnabled, required this.onToggle});

  final bool isBwEnabled;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Container(
      padding: EdgeInsets.only(
        top: AppSpacing.md,
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        bottom: bottomPadding + AppSpacing.lg,
      ),
      decoration: const BoxDecoration(
        gradient: AppGradients.previewBottomOverlay,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'B&W Filter',
                style: AppTypography.body.copyWith(
                  fontWeight: FontWeight.w500,
                  color: isBwEnabled
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: AppSpacing.smd),
              _BwToggle(isEnabled: isBwEnabled, onToggle: onToggle),
            ],
          ),
        ],
      ),
    );
  }
}

/// Custom B&W toggle switch matching the v6 Figma design.
///
/// Track: 48x28px, rounded 14px.
/// - Off: [AppColors.surfaceContainer] background.
/// - On: [AppColors.primary] background.
///
/// Knob: 22x22px white circle, 3px inset from track edges.
/// - Off: left-aligned (left: 3px).
/// - On: right-aligned (left: 23px).
///
/// Uses [AnimatedContainer] for smooth slide and color transitions.
class _BwToggle extends StatelessWidget {
  const _BwToggle({required this.isEnabled, required this.onToggle});

  final bool isEnabled;
  final VoidCallback onToggle;

  static const double _trackWidth = 48;
  static const double _trackHeight = 28;
  static const double _trackRadius = 14;
  static const double _knobSize = 22;
  static const double _knobInset = 3;
  static const double _knobOffLeft = _knobInset;
  static const double _knobOnLeft = _trackWidth - _knobSize - _knobInset;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onToggle,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        width: _trackWidth,
        height: _trackHeight,
        decoration: BoxDecoration(
          color: isEnabled ? AppColors.primary : AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(_trackRadius),
        ),
        child: Stack(
          children: [
            AnimatedPositioned(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              top: _knobInset,
              left: isEnabled ? _knobOnLeft : _knobOffLeft,
              child: Container(
                width: _knobSize,
                height: _knobSize,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Circular icon button matching the v6 Figma `icon-btn` component.
///
/// 40x40px circle, `rgba(255,255,255,0.06)` background.
class _IconButton extends StatelessWidget {
  const _IconButton({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.06),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: child,
      ),
    );
  }
}

/// Zoom level indicator pill shown during zoom gestures.
///
/// Displays the current zoom scale (e.g. "2.0x") inside a rounded pill
/// with a semi-transparent dark background, matching the v6 Figma "Zoomed"
/// state (bottom: 100px from bottom, centered, rgba(0,0,0,0.6) bg,
/// radius-full, 6px 16px padding, 13px/w600 text).
class _ZoomIndicatorPill extends StatelessWidget {
  const _ZoomIndicatorPill({required this.scale});

  final double scale;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: AppRadii.full,
      ),
      child: Text(
        '${scale.toStringAsFixed(1)}x',
        style: AppTypography.caption.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}
