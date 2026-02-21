import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:application/app/routes.dart';
import 'package:application/design_system/tokens/tokens.dart';
import 'package:application/design_system/widgets/widgets.dart';
import 'package:application/features/processing/presentation/controllers/processing_controller.dart';

/// Processing screen that auto-detects content type, shows animated progress,
/// and handles error states (generic, no faces, no text).
///
/// Matches the v6 Figma screens:
/// - "4. Processing" (in-progress with thumbnail, progress bar, step label)
/// - "Processing -- Error" (generic failure with retry actions)
/// - "Processing -- No Faces" (zero faces detected, offer document fallback)
/// - "Processing -- No Text" (zero text found, offer face fallback)
class ProcessingScreen extends GetView<ProcessingController> {
  const ProcessingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isProcessing = !controller.hasError.value;

      return PopScope(
        canPop: !isProcessing,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          _showCancelConfirmation(context);
        },
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: Obx(() {
              if (controller.hasError.value) {
                return switch (controller.errorType.value) {
                  'no_faces' => const _NoFacesState(),
                  'no_text' => const _NoTextState(),
                  _ => const _ErrorState(),
                };
              }

              return const _ProcessingState();
            }),
          ),
        ),
      );
    });
  }

  /// Shows a confirmation dialog when the user tries to navigate back
  /// while processing is in progress.
  void _showCancelConfirmation(BuildContext context) {
    showAppBottomSheet(
      context,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Cancel Processing?', style: AppTypography.sheetTitle),
          const SizedBox(height: 6),
          const Text(
            'The current image is still being processed. '
            'Are you sure you want to cancel?',
            style: AppTypography.sheetBody,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          AppPrimaryButton(
            label: 'Cancel Processing',
            onPressed: () {
              Get.back(); // close sheet
              controller.cancel();
            },
          ),
          const SizedBox(height: 10),
          AppSecondaryButton(
            label: 'Continue Processing',
            onPressed: () => Get.back(),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// Processing in-progress state
// =============================================================================

/// In-progress state showing image thumbnail, animated progress bar, step
/// label, and Cancel button.
///
/// Matches the v6 Figma "4. Processing" screen layout:
/// - Centered 120x120 surface-bg thumbnail with rounded-md corners
/// - "Processing..." title (22px/700)
/// - AppProgressBar (max-width 260)
/// - Step label (13px, textSecondary)
/// - Cancel text button
class _ProcessingState extends GetView<ProcessingController> {
  const _ProcessingState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Image thumbnail (120x120, surface bg, rounded-md).
            _ImageThumbnail(imagePath: controller.imagePath),
            const SizedBox(height: 24),

            // "Processing..." title.
            const Text('Processing...', style: AppTypography.pageTitle),
            const SizedBox(height: 24),

            // Progress bar (max-width 260).
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: Obx(
                () => AppProgressBar(progress: controller.progress.value),
              ),
            ),
            const SizedBox(height: 14),

            // Step label (cross-fades between steps).
            Obx(
              () => AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Text(
                  controller.currentStep.value.label,
                  key: ValueKey(controller.currentStep.value),
                  style: AppTypography.caption,
                ),
              ),
            ),
            const SizedBox(height: 48),

            // Cancel button.
            AppTextButton(label: 'Cancel', onPressed: controller.cancel),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// Generic error state
// =============================================================================

/// Error state shown when processing fails for a generic reason.
///
/// Matches the v6 Figma "Processing -- Error" screen:
/// - AppStateIcon.error with alert circle icon
/// - "Processing Failed" title (18px/600)
/// - Description text
/// - "Retry" primary button
/// - "Pick Another Image" secondary button
/// - "Go Home" text button
class _ErrorState extends GetView<ProcessingController> {
  const _ErrorState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Error state icon.
            const AppStateIcon.error(
              child: Icon(
                Icons.error_outline_rounded,
                color: AppColors.error,
                size: 36,
              ),
            ),
            const SizedBox(height: 16),

            // Title.
            const Text('Processing Failed', style: AppTypography.sheetTitle),
            const SizedBox(height: 6),

            // Description.
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: const Text(
                "We couldn't process this image. The file may be "
                'corrupted or unsupported.',
                style: AppTypography.sheetBody,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 32),

            // Action buttons.
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: Column(
                children: [
                  AppPrimaryButton(
                    label: 'Retry',
                    onPressed: controller.retryProcessing,
                  ),
                  const SizedBox(height: 10),
                  AppSecondaryButton(
                    label: 'Pick Another Image',
                    onPressed: controller.pickAnotherImage,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Go Home text button.
            AppTextButton(
              label: 'Go Home',
              onPressed: () => Get.offAllNamed(AppRoutes.home),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// No Faces Detected state
// =============================================================================

/// State shown when face detection finds zero faces.
///
/// Matches the v6 Figma "Processing -- No Faces" screen:
/// - AppStateIcon.muted with person-off icon
/// - "No Faces Detected" title (18px/600)
/// - "Try a photo with clear, visible faces." description
/// - "Try Another Photo" primary button
/// - "Scan as Document" secondary button
/// - "Go Home" text button
class _NoFacesState extends GetView<ProcessingController> {
  const _NoFacesState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Muted state icon -- person with slash.
            const AppStateIcon.muted(
              child: Icon(
                Icons.person_off_outlined,
                color: AppColors.textSecondary,
                size: 36,
              ),
            ),
            const SizedBox(height: 16),

            // Title.
            const Text('No Faces Detected', style: AppTypography.sheetTitle),
            const SizedBox(height: 6),

            // Description.
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: const Text(
                'Try a photo with clear, visible faces.',
                style: AppTypography.sheetBody,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 32),

            // Action buttons.
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: Column(
                children: [
                  AppPrimaryButton(
                    label: 'Try Another Photo',
                    onPressed: controller.pickAnotherImage,
                  ),
                  const SizedBox(height: 10),
                  AppSecondaryButton(
                    label: 'Scan as Document',
                    onPressed: controller.retryAsDocument,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Go Home text button.
            AppTextButton(
              label: 'Go Home',
              onPressed: () => Get.offAllNamed(AppRoutes.home),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// No Text Found state
// =============================================================================

/// State shown when text recognition finds no text.
///
/// Matches the v6 Figma "Processing -- No Text" screen:
/// - AppStateIcon.muted with document-slash icon
/// - "No Text Found" title (18px/600)
/// - "Make sure the document is well-lit and in focus." description
/// - "Try Another Photo" primary button
/// - "Process as Face" secondary button
/// - "Go Home" text button
class _NoTextState extends GetView<ProcessingController> {
  const _NoTextState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Muted state icon -- document with slash.
            const AppStateIcon.muted(
              child: Icon(
                Icons.content_paste_off_outlined,
                color: AppColors.textSecondary,
                size: 36,
              ),
            ),
            const SizedBox(height: 16),

            // Title.
            const Text('No Text Found', style: AppTypography.sheetTitle),
            const SizedBox(height: 6),

            // Description.
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: const Text(
                'Make sure the document is well-lit and in focus.',
                style: AppTypography.sheetBody,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 32),

            // Action buttons.
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: Column(
                children: [
                  AppPrimaryButton(
                    label: 'Try Another Photo',
                    onPressed: controller.pickAnotherImage,
                  ),
                  const SizedBox(height: 10),
                  AppSecondaryButton(
                    label: 'Process as Face',
                    onPressed: controller.retryAsFace,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Go Home text button.
            AppTextButton(
              label: 'Go Home',
              onPressed: () => Get.offAllNamed(AppRoutes.home),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// Shared sub-widgets
// =============================================================================

/// 120x120 image thumbnail with surface background and rounded-md corners.
///
/// Displays the input image being processed. Falls back to a placeholder
/// landscape icon if the file does not exist.
class _ImageThumbnail extends StatelessWidget {
  const _ImageThumbnail({required this.imagePath});

  final String imagePath;

  @override
  Widget build(BuildContext context) {
    final file = File(imagePath);

    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadii.md,
      ),
      clipBehavior: Clip.antiAlias,
      child: file.existsSync()
          ? Image.file(file, width: 120, height: 120, fit: BoxFit.cover)
          : const Center(
              child: Icon(
                Icons.image_outlined,
                color: AppColors.textSecondary,
                size: 48,
              ),
            ),
    );
  }
}
