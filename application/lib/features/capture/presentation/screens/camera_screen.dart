import 'dart:io' show Platform;
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import 'package:application/app/app.dart';
import 'package:application/app/routes.dart';
import 'package:application/design_system/tokens/tokens.dart';
import 'package:application/design_system/widgets/widgets.dart';
import 'package:application/features/capture/presentation/controllers/camera_controller.dart';
import 'package:application/features/capture/presentation/widgets/detection_overlay.dart';

/// Full-screen camera capture screen with viewfinder and overlay controls.
///
/// Matches the v6 Figma "3. Camera" screen:
/// - Edge-to-edge camera preview
/// - Top overlay bar: back button (left), flash toggle (right)
/// - Bottom overlay bar: gallery thumbnail (left), shutter (center), flip (right)
/// - Dark gradient overlays on top and bottom
/// - Real-time face detection bounding boxes over the camera preview
///
/// When camera permission is denied, displays the "Camera -- No Permission"
/// state with recovery options (Open Settings, Use Gallery Instead).
///
/// Uses [RouteAware] to pause the camera when covered by another route and
/// resume it when the user navigates back (including iOS swipe-back gesture).
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> with RouteAware {
  late final AppCameraController _controller;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<AppCameraController>();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is ModalRoute<void>) {
      routeObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    super.dispose();
  }

  /// Called when a route is pushed on top of this one (camera becomes hidden).
  @override
  void didPushNext() {
    _controller.pauseCamera();
  }

  /// Called when the route above this one is popped (camera becomes visible).
  @override
  void didPopNext() {
    _controller.resumeCamera();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A10),
      body: Obx(() {
        if (_controller.isRequestingPermission.value) {
          return const _CameraLoadingState(
            key: ValueKey('camera-loading-permission'),
          );
        }

        // Permission denied state.
        if (!_controller.hasPermission.value) {
          return _NoPermissionState(
            onOpenSettings: _controller.openSettings,
            onUseGallery: _controller.pickFromGallery,
          );
        }

        // Crossfade between loading indicator, error state, and camera viewfinder.
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeIn,
          child: _controller.isInitialized.value
              ? _CameraViewfinder(
                  key: const ValueKey('camera-viewfinder'),
                  controller: _controller,
                )
              : _controller.isInitializing.value
              ? const _CameraLoadingState(key: ValueKey('camera-loading'))
              : _controller.hasInitError.value
              ? _CameraErrorState(
                  key: const ValueKey('camera-error'),
                  onRetry: _controller.retryInit,
                  onUseGallery: _controller.pickFromGallery,
                )
              : const _CameraLoadingState(key: ValueKey('camera-loading-idle')),
        );
      }),
    );
  }
}

// =============================================================================
// Camera viewfinder with overlays
// =============================================================================

/// The main camera preview area with top and bottom overlay bars and an
/// optional real-time face detection overlay.
class _CameraViewfinder extends StatelessWidget {
  const _CameraViewfinder({required this.controller, super.key});

  final AppCameraController controller;

  CameraValue? _readCameraValue(CameraController cameraCtrl) {
    try {
      return cameraCtrl.value;
    } on CameraException {
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);

    return Stack(
      fit: StackFit.expand,
      children: [
        // Camera preview -- fills the entire screen.
        Obx(() {
          final cameraCtrl = controller.cameraController;
          final cameraValue = cameraCtrl == null
              ? null
              : _readCameraValue(cameraCtrl);
          if (!controller.isInitialized.value ||
              cameraCtrl == null ||
              cameraValue == null ||
              !cameraValue.isInitialized) {
            return const SizedBox.expand();
          }
          return _buildCameraPreview(mediaQuery, cameraCtrl);
        }),

        // Face detection overlay -- between preview and UI overlays.
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Obx(() {
                final faces = controller.detectedFaces;
                final shouldShowOverlay =
                    controller.isOverlayVisible.value && faces.isNotEmpty;

                return AnimatedOpacity(
                  opacity: shouldShowOverlay ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: faces.isNotEmpty
                      ? DetectionOverlay(
                          faceRects: _mapFacesToScreen(
                            faces: faces,
                            screenSize: Size(
                              constraints.maxWidth,
                              constraints.maxHeight,
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                );
              });
            },
          ),
        ),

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
  Widget _buildCameraPreview(
    MediaQueryData mediaQuery,
    CameraController cameraCtrl,
  ) {
    final cameraValue = _readCameraValue(cameraCtrl);
    if (cameraValue == null || !cameraValue.isInitialized) {
      return const SizedBox.expand();
    }
    final previewSize = cameraValue.previewSize;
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

  /// Maps face bounding boxes from camera sensor coordinates to screen
  /// display coordinates.
  ///
  /// The camera sensor reports face rectangles in its native coordinate
  /// space (landscape, e.g. 1920x1080). The preview is displayed in
  /// portrait using `FittedBox(fit: BoxFit.cover)`, which scales the
  /// image up to fill the screen and clips overflow.
  ///
  /// Steps:
  /// 1. Determine the camera image dimensions in portrait orientation
  ///    (swap width/height since the sensor is landscape).
  /// 2. Compute the uniform scale factor used by BoxFit.cover:
  ///    `scale = max(screenW / imageW, screenH / imageH)`.
  /// 3. Compute the offset caused by clipping.
  /// 4. Apply scale + offset to each bounding box.
  /// 5. For front camera: mirror X coordinates horizontally.
  List<Rect> _mapFacesToScreen({
    required List<Rect> faces,
    required Size screenSize,
  }) {
    final cameraCtrl = controller.cameraController;
    if (cameraCtrl == null) return const [];

    final cameraValue = _readCameraValue(cameraCtrl);
    if (cameraValue == null || !cameraValue.isInitialized) return const [];

    final previewSize = cameraValue.previewSize;
    if (previewSize == null) return const [];

    // Camera previewSize is in landscape sensor orientation.
    // Image dimensions as displayed in portrait:
    final imageWidth = previewSize.height;
    final imageHeight = previewSize.width;

    final screenWidth = screenSize.width;
    final screenHeight = screenSize.height;

    // BoxFit.cover scale factor.
    final scaleX = screenWidth / imageWidth;
    final scaleY = screenHeight / imageHeight;
    final scale = scaleX > scaleY ? scaleX : scaleY;

    // Offset caused by cover-clipping (centered).
    final scaledImageWidth = imageWidth * scale;
    final scaledImageHeight = imageHeight * scale;
    final offsetX = (scaledImageWidth - screenWidth) / 2;
    final offsetY = (scaledImageHeight - screenHeight) / 2;

    // On Android, the front camera image stream provides non-mirrored
    // frames while CameraPreview displays a mirrored video, so we must
    // mirror ML Kit coordinates manually. On iOS, the platform already
    // mirrors both the preview texture and the image stream for the front
    // camera, so no additional transform is needed.
    final mirrorX = controller.isFrontCamera.value && Platform.isAndroid;

    return faces.map((rect) {
      // Scale the bounding box from image space to scaled-image space,
      // then shift by the clip offset.
      double left = rect.left * scale - offsetX;
      double top = rect.top * scale - offsetY;
      double right = rect.right * scale - offsetX;
      double bottom = rect.bottom * scale - offsetY;

      if (mirrorX) {
        final mirroredLeft = screenWidth - right;
        final mirroredRight = screenWidth - left;
        left = mirroredLeft;
        right = mirroredRight;
      }

      return ui.Rect.fromLTRB(left, top, right, bottom);
    }).toList();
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
          Obx(() {
            final isFlashOn = controller.isFlashOn.value;
            return _CircleButton(
              onTap: controller.toggleFlash,
              size: 40,
              color: AppColors.textPrimary.withValues(alpha: 0.20),
              child: Icon(
                isFlashOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                color: AppColors.textPrimary,
                size: 20,
              ),
            );
          }),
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
    HapticFeedback.mediumImpact();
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
// Camera loading state
// =============================================================================

/// Loading state displayed while the camera is initializing.
///
/// Shows a centered [CircularProgressIndicator] with a subtle "Initializing
/// camera..." label on a dark background matching the camera screen's
/// `backgroundColor`. Used as the "before" child in the [AnimatedSwitcher]
/// so the transition to the live preview is a smooth crossfade.
class _CameraLoadingState extends StatelessWidget {
  const _CameraLoadingState({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 36,
            height: 36,
            child: CircularProgressIndicator(
              color: AppColors.primary,
              strokeWidth: 3,
            ),
          ),
          SizedBox(height: 16),
          Text(
            'Initializing camera...',
            style: TextStyle(
              fontFamily: '.SF Pro Display',
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// Camera error state
// =============================================================================

/// Error state shown when the camera failed to initialize.
///
/// Provides a retry action plus a fallback to the gallery.
class _CameraErrorState extends StatelessWidget {
  const _CameraErrorState({
    required this.onRetry,
    required this.onUseGallery,
    super.key,
  });

  final VoidCallback onRetry;
  final VoidCallback onUseGallery;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 280),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.videocam_off_outlined,
                color: AppColors.textSecondary,
                size: 34,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Camera Unavailable',
              style: AppTypography.sheetTitle,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            const Text(
              'We could not start the camera. Try again or pick an image.',
              style: AppTypography.sheetBody,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 240),
              child: Column(
                children: [
                  AppPrimaryButton(label: 'Try Again', onPressed: onRetry),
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
