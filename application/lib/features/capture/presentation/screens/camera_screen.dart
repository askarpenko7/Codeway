import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:application/app/routes.dart';
import 'package:application/design_system/tokens/tokens.dart';
import 'package:application/design_system/widgets/widgets.dart';
import 'package:application/features/capture/presentation/controllers/camera_controller.dart';

/// Full-screen camera capture screen with viewfinder and overlay controls.
///
/// Matches the v6 Figma "3. Camera" screen:
/// - Edge-to-edge camera preview
/// - Top overlay bar: back button (left), flash toggle (right)
/// - Bottom overlay bar: gallery thumbnail (left), shutter (center), flip (right)
/// - Dark gradient overlays on top and bottom
///
/// When camera permission is denied, displays the "Camera -- No Permission"
/// state with recovery options (Open Settings, Use Gallery Instead).
class CameraScreen extends GetView<AppCameraController> {
  const CameraScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A10),
      body: Obx(() {
        // Permission denied state.
        if (!controller.hasPermission.value) {
          return _NoPermissionState(
            onOpenSettings: controller.openSettings,
            onUseGallery: controller.pickFromGallery,
          );
        }

        // Camera initializing.
        if (!controller.isInitialized.value) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        // Camera ready -- show viewfinder with overlays.
        return _CameraViewfinder(controller: controller);
      }),
    );
  }
}

// =============================================================================
// Camera viewfinder with overlays
// =============================================================================

/// The main camera preview area with top and bottom overlay bars.
class _CameraViewfinder extends StatelessWidget {
  const _CameraViewfinder({required this.controller});

  final AppCameraController controller;

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);

    return Stack(
      fit: StackFit.expand,
      children: [
        // Camera preview -- fills the entire screen.
        _buildCameraPreview(mediaQuery),

        // Top overlay bar.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: _TopOverlay(
            topPadding: mediaQuery.padding.top,
            controller: controller,
          ),
        ),

        // Bottom overlay bar.
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: _BottomOverlay(
            bottomPadding: mediaQuery.padding.bottom,
            controller: controller,
          ),
        ),
      ],
    );
  }

  /// Builds a full-screen camera preview that fills and clips to avoid
  /// letterboxing.
  Widget _buildCameraPreview(MediaQueryData mediaQuery) {
    final cameraCtrl = controller.cameraController!;
    final previewSize = cameraCtrl.value.previewSize;
    if (previewSize == null) {
      return const SizedBox.expand();
    }

    // previewSize is reported in landscape (sensor) orientation.
    // Swap width/height so FittedBox knows the portrait dimensions.
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: previewSize.height,
          height: previewSize.width,
          child: CameraPreview(cameraCtrl),
        ),
      ),
    );
  }
}

// =============================================================================
// Top overlay
// =============================================================================

/// Top overlay bar with back button (left) and flash toggle (right).
///
/// Uses [AppGradients.previewTopOverlay] for the dark gradient.
class _TopOverlay extends StatelessWidget {
  const _TopOverlay({required this.topPadding, required this.controller});

  final double topPadding;
  final AppCameraController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        top: topPadding + 8,
        left: 20,
        right: 20,
        bottom: 16,
      ),
      decoration: const BoxDecoration(gradient: AppGradients.previewTopOverlay),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Back button.
          _CircleButton(
            onTap: () => Get.back(),
            child: const Icon(
              Icons.chevron_left_rounded,
              color: AppColors.textPrimary,
              size: 24,
            ),
          ),

          // Flash toggle.
          Obx(
            () => _CircleButton(
              onTap: controller.toggleFlash,
              child: Icon(
                controller.isFlashOn.value
                    ? Icons.flash_on_rounded
                    : Icons.flash_off_rounded,
                color: controller.isFlashOn.value
                    ? AppColors.textPrimary
                    : AppColors.textSecondary,
                size: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// Bottom overlay
// =============================================================================

/// Bottom overlay bar with gallery thumbnail (left), shutter (center),
/// and camera flip (right).
///
/// Uses [AppGradients.cameraBottomOverlay] for the dark gradient.
class _BottomOverlay extends StatelessWidget {
  const _BottomOverlay({required this.bottomPadding, required this.controller});

  final double bottomPadding;
  final AppCameraController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: 20,
        bottom: bottomPadding + 20,
      ),
      decoration: const BoxDecoration(
        gradient: AppGradients.cameraBottomOverlay,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Gallery preview thumbnail (placeholder icon).
          _GalleryThumbnail(onTap: controller.pickFromGallery),

          // Shutter button.
          _ShutterButton(controller: controller),

          // Camera flip button.
          _CircleButton(
            size: 48,
            color: const Color(0x1AFFFFFF), // rgba(255,255,255,0.1)
            onTap: controller.flipCamera,
            child: const Icon(
              Icons.cameraswitch_rounded,
              color: AppColors.textPrimary,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// Shutter button
// =============================================================================

/// 72px shutter button matching the v6 Figma design.
///
/// White ring (3px border) with white filled inner circle. Tapping takes a
/// picture and navigates to the processing screen with the captured file path.
class _ShutterButton extends StatelessWidget {
  const _ShutterButton({required this.controller});

  final AppCameraController controller;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _onTap(),
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 72,
        height: 72,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
        ),
        child: Container(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Future<void> _onTap() async {
    final path = await controller.takePicture();
    if (path != null) {
      Get.toNamed(AppRoutes.processing, arguments: path);
    }
  }
}

// =============================================================================
// Gallery thumbnail
// =============================================================================

/// 48px gallery thumbnail placeholder matching the v6 Figma "Gallery Preview"
/// component.
///
/// Shows a placeholder image icon. Tapping opens the system image picker.
class _GalleryThumbnail extends StatelessWidget {
  const _GalleryThumbnail({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.surfaceContainer,
          borderRadius: AppRadii.xs,
          border: Border.all(
            color: const Color(0x26FFFFFF), // rgba(255,255,255,0.15)
            width: 2,
          ),
        ),
        alignment: Alignment.center,
        child: const Icon(
          Icons.image_outlined,
          color: AppColors.textSecondary,
          size: 20,
        ),
      ),
    );
  }
}

// =============================================================================
// Circle button helper
// =============================================================================

/// Reusable circle button used for the back button, flash toggle, and camera
/// flip controls.
class _CircleButton extends StatelessWidget {
  const _CircleButton({
    required this.onTap,
    required this.child,
    this.size = 36,
    this.color = const Color(0x0FFFFFFF), // rgba(255,255,255,0.06)
  });

  final VoidCallback onTap;
  final Widget child;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        alignment: Alignment.center,
        child: child,
      ),
    );
  }
}

// =============================================================================
// No-permission state
// =============================================================================

/// Camera permission denied state matching the v6 Figma "Camera -- No
/// Permission" screen.
///
/// Shows: back button (top-left), centered state icon, title, description,
/// "Open Settings" primary button, and "Use Gallery Instead" secondary button.
class _NoPermissionState extends StatelessWidget {
  const _NoPermissionState({
    required this.onOpenSettings,
    required this.onUseGallery,
  });

  final VoidCallback onOpenSettings;
  final VoidCallback onUseGallery;

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Column(
      children: [
        // Top bar with just back button (no title per Figma).
        Padding(
          padding: EdgeInsets.only(
            top: topPadding + 12,
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            bottom: 12,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: _CircleButton(
              onTap: () => Get.back(),
              child: const Icon(
                Icons.chevron_left_rounded,
                color: AppColors.textPrimary,
                size: 24,
              ),
            ),
          ),
        ),

        // Centered content.
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // State icon with crossed-out camera.
                  const AppStateIcon.muted(
                    child: Icon(
                      Icons.no_photography_outlined,
                      color: AppColors.textSecondary,
                      size: 36,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Title.
                  const Text(
                    'Camera Access Required',
                    style: AppTypography.sheetTitle,
                  ),
                  const SizedBox(height: 6),

                  // Description.
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 260),
                    child: const Text(
                      'Allow camera access in Settings to take photos.',
                      style: AppTypography.sheetBody,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Buttons.
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 260),
                    child: Column(
                      children: [
                        AppPrimaryButton(
                          label: 'Open Settings',
                          onPressed: onOpenSettings,
                        ),
                        const SizedBox(height: 10),
                        AppSecondaryButton(
                          label: 'Use Gallery Instead',
                          onPressed: onUseGallery,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
