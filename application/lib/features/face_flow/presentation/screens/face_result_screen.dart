import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import 'package:application/app/routes.dart';
import 'package:application/core/utils/date_formatter.dart';
import 'package:application/design_system/tokens/tokens.dart';
import 'package:application/design_system/widgets/widgets.dart';
import 'package:application/features/face_flow/presentation/controllers/face_result_controller.dart';

/// Face Result screen displaying a before/after comparison of the original
/// and processed images.
///
/// Matches the v6 Figma "Face Result" design with two variants:
/// - **New result** (from processing): Shows "Done" button at the bottom that
///   saves to history and navigates home.
/// - **From history** (already saved): No "Done" button; back navigates to
///   the previous screen.
///
/// Features:
/// - [AppTopBar] with "Face Result" title and back button
/// - Date label (13px, textSecondary)
/// - [BeforeAfterSlider] with original and processed images; expand icon
///   navigates to full-screen preview
/// - [AppActionBar] with Share, Save, and Delete actions
class FaceResultScreen extends GetView<FaceResultController> {
  const FaceResultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final canPop = controller.isSaved.value || controller.result.value == null;
      return PopScope(
        canPop: canPop,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          _handleBackAttempt(context);
        },
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: Obx(() {
              final result = controller.result.value;
              if (result == null) {
                return _NotFoundState(onGoBack: () => Get.back());
              }

              return _FaceResultLayout(
                inputPath: result.inputPath,
                outputPath: result.outputPath,
                // Only show date for items loaded from history (already saved).
                createdAt: controller.isSaved.value
                    ? controller.createdAt.value
                    : null,
                isSaved: controller.isSaved.value,
                onBack: () => _handleBackAttempt(context),
                onShare: controller.shareItem,
                onSave: () => _handleSave(context),
                onDelete: () => _showDeleteConfirmation(context),
                onDone: controller.saveToHistory,
                onExpand: () =>
                    _navigateToPreview(result.inputPath, result.outputPath),
              );
            }),
          ),
        ),
      );
    });
  }

  // ---------------------------------------------------------------------------
  // Action handlers
  // ---------------------------------------------------------------------------

  Future<void> _handleSave(BuildContext context) async {
    final success = await controller.saveToGallery();
    if (context.mounted) {
      showAppSnackbar(
        context,
        success ? 'Saved to gallery' : 'Failed to save to gallery',
      );
    }
  }

  void _handleBackAttempt(BuildContext context) {
    if (controller.isSaved.value || controller.result.value == null) {
      Get.back();
      return;
    }
    _showUnsavedExitConfirmation(context);
  }

  void _showUnsavedExitConfirmation(BuildContext context) {
    final rootNav = Navigator.of(context, rootNavigator: true);
    showAppBottomSheet(
      context,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Leave without saving?', style: AppTypography.sheetTitle),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'Your current result will not be saved to history. '
            'Are you sure you want to leave this screen?',
            style: AppTypography.sheetBody,
          ),
          const SizedBox(height: AppSpacing.lg),
          AppSecondaryButton(
            label: 'Leave Without Saving',
            isDanger: true,
            onPressed: () {
              rootNav.pop();
              Get.back();
            },
          ),
          const SizedBox(height: 10),
          AppSecondaryButton(
            label: 'Stay Here',
            onPressed: () => rootNav.pop(),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context) {
    // Use rootNavigator to match showModalBottomSheet's default
    // useRootNavigator: true.
    final rootNav = Navigator.of(context, rootNavigator: true);

    showAppBottomSheet(
      context,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Delete this item?', style: AppTypography.sheetTitle),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'This action cannot be undone. The result and history entry '
            'will be permanently removed.',
            style: AppTypography.sheetBody,
          ),
          const SizedBox(height: AppSpacing.lg),
          AppSecondaryButton(
            label: 'Delete Permanently',
            isDanger: true,
            onPressed: () async {
              HapticFeedback.heavyImpact();
              rootNav.pop();
              final success = await controller.deleteItem();
              Get.offAllNamed(AppRoutes.home);
              if (context.mounted && success) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  final ctx = Get.context;
                  if (ctx != null) {
                    showAppSnackbar(ctx, 'Item deleted');
                  }
                });
              }
            },
          ),
          const SizedBox(height: 10),
          AppSecondaryButton(
            label: 'Cancel',
            onPressed: () => rootNav.pop(),
          ),
        ],
      ),
    );
  }

  void _navigateToPreview(String inputPath, String outputPath) {
    Get.toNamed(
      AppRoutes.fullScreenPreview,
      arguments: {'inputPath': inputPath, 'outputPath': outputPath},
    );
  }
}

// =============================================================================
// Private sub-widgets
// =============================================================================

/// Shown when the result could not be loaded (e.g. invalid arguments).
class _NotFoundState extends StatelessWidget {
  const _NotFoundState({required this.onGoBack});

  final VoidCallback onGoBack;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppStateIcon.error(
              child: Icon(
                Icons.error_outline_rounded,
                color: AppColors.error,
                size: 36,
              ),
            ),
            const SizedBox(height: 16),
            const Text('Result not found', style: AppTypography.sheetTitle),
            const SizedBox(height: 6),
            const Text(
              'The processing result could not be loaded.',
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
    );
  }
}

/// Main layout for the Face Result screen.
///
/// Adapts between new result (with "Done" button) and from-history (without).
class _FaceResultLayout extends StatelessWidget {
  const _FaceResultLayout({
    required this.inputPath,
    required this.outputPath,
    this.createdAt,
    required this.isSaved,
    required this.onBack,
    required this.onShare,
    required this.onSave,
    required this.onDelete,
    required this.onDone,
    required this.onExpand,
  });

  final String inputPath;
  final String outputPath;

  /// The creation date for display. Null when showing a new (unsaved) result,
  /// so the date label is hidden.
  final DateTime? createdAt;
  final bool isSaved;
  final VoidCallback onBack;
  final VoidCallback onShare;
  final VoidCallback onSave;
  final VoidCallback onDelete;
  final VoidCallback onDone;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppTopBar(title: 'Face Result', showBack: true, onBack: onBack),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Date label -- only shown for items loaded from history
                if (createdAt != null) ...[
                  Text(
                    DateFormatter.dateAndTime(createdAt!),
                    style: AppTypography.caption,
                  ),
                  const SizedBox(height: 10),
                ],

                // Before/After slider (tap image or expand button for
                // full-screen preview). Expanded so it fills available
                // vertical space and tall images don't overflow.
                Expanded(
                  child: GestureDetector(
                    onTap: onExpand,
                    child: BeforeAfterSlider(
                      beforeImagePath: inputPath,
                      afterImagePath: outputPath,
                      onExpandTap: onExpand,
                    ),
                  ),
                ),

                // Action bar
                _buildActionBar(),

                // Done button for new results only
                if (!isSaved) ...[
                  AppPrimaryButton(label: 'Done', onPressed: onDone),
                  const SizedBox(height: AppSpacing.lg),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionBar() {
    return AppActionBar(
      items: [
        ActionBarItem(
          icon: const Icon(
            Icons.share_outlined,
            color: AppColors.textPrimary,
            size: 20,
          ),
          label: 'Share',
          onTap: onShare,
        ),
        ActionBarItem(
          icon: const Icon(
            Icons.download_outlined,
            color: AppColors.textPrimary,
            size: 20,
          ),
          label: 'Save',
          onTap: onSave,
        ),
        ActionBarItem(
          icon: const Icon(
            Icons.delete_outline_rounded,
            color: AppColors.error,
            size: 20,
          ),
          label: 'Delete',
          isDestructive: true,
          onTap: onDelete,
        ),
      ],
    );
  }
}
