import 'package:flutter/material.dart';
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
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Obx(() {
          final result = controller.result.value;
          if (result == null) {
            return _NotFoundState(onGoBack: () => Get.back());
          }

          return Stack(
            children: [
              _FaceResultLayout(
                inputPath: result.inputPath,
                outputPath: result.outputPath,
                // Only show date for items loaded from history (already saved).
                createdAt: controller.isSaved.value
                    ? controller.createdAt.value
                    : null,
                isSaved: controller.isSaved.value,
                onShare: controller.shareItem,
                onSave: () => _handleSave(context),
                onDelete: () => _showDeleteConfirmation(context),
                onDone: controller.saveToHistory,
                onExpand: () =>
                    _navigateToPreview(result.inputPath, result.outputPath),
              ),
              if (controller.isSharing.value) const _SharingOverlay(),
            ],
          );
        }),
      ),
    );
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

  void _showDeleteConfirmation(BuildContext context) {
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
              Navigator.of(context).pop();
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
            onPressed: () => Navigator.of(context).pop(),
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
  final VoidCallback onShare;
  final VoidCallback onSave;
  final VoidCallback onDelete;
  final VoidCallback onDone;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const AppTopBar(title: 'Face Result', showBack: true),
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
                // full-screen preview)
                GestureDetector(
                  onTap: onExpand,
                  child: BeforeAfterSlider(
                    beforeImagePath: inputPath,
                    afterImagePath: outputPath,
                    onExpandTap: onExpand,
                  ),
                ),

                // Action bar
                _buildActionBar(),

                // Spacer + Done button for new results only
                if (!isSaved) ...[
                  const Spacer(),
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

/// Semi-transparent overlay with a centered spinner, shown while the system
/// share sheet is being prepared.
class _SharingOverlay extends StatelessWidget {
  const _SharingOverlay();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0x80000000),
      child: SizedBox.expand(
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      ),
    );
  }
}
