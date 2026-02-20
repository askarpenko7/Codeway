import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:application/app/routes.dart';
import 'package:application/core/utils/date_formatter.dart';
import 'package:application/design_system/tokens/tokens.dart';
import 'package:application/design_system/widgets/widgets.dart';
import 'package:application/features/document_flow/presentation/controllers/document_result_controller.dart';

/// Document Result screen displaying PDF metadata and actions.
///
/// Matches the v6 Figma "Document Result" design with two variants:
/// - **New result** (from processing): Shows "Done" button that saves to
///   history and navigates home. Metadata shows page count and file size only.
/// - **From history** (already saved): No "Done" button. Metadata includes
///   date. Back button navigates to the previous screen.
///
/// Features:
/// - [AppTopBar] with "PDF Created" title and back button
/// - Document thumbnail preview (fallback to [AppPdfBadge] if file missing)
/// - Document title (22px/700)
/// - Metadata line ("1 page - {size} KB" or "1 page - {size} KB - {date}")
/// - [AppActionBar] with Share, Save, View, and Delete actions
/// - "Done" primary button (only for new results)
class DocumentResultScreen extends GetView<DocumentResultController> {
  const DocumentResultScreen({super.key});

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
              _DocumentResultLayout(
                title: controller.title.value,
                outputPath: result.outputPath,
                pageCount: controller.pageCount,
                fileSizeKb: controller.fileSizeKb,
                createdAt: controller.isSaved.value
                    ? controller.createdAt.value
                    : null,
                isSaved: controller.isSaved.value,
                onShare: controller.shareItem,
                onSave: () => _handleSave(context),
                onDelete: () => _showDeleteConfirmation(context),
                onView: () => _navigateToPreview(result.outputPath),
                onDone: controller.saveToHistory,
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

  void _navigateToPreview(String outputPath) {
    if (!File(outputPath).existsSync()) return;

    Get.toNamed(
      AppRoutes.fullScreenPreview,
      arguments: <String, dynamic>{
        'inputPath': outputPath,
        'outputPath': outputPath,
        'hideToggle': true,
      },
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

/// Main layout for the Document Result screen.
///
/// Adapts between new result (with "Done" button) and from-history (without).
/// Matches the v6 Figma "Document Result" centered layout: document thumbnail,
/// title, metadata, action bar (Share, Save, View, Delete), optional "Done" button.
class _DocumentResultLayout extends StatelessWidget {
  const _DocumentResultLayout({
    required this.title,
    required this.outputPath,
    required this.pageCount,
    this.fileSizeKb,
    this.createdAt,
    required this.isSaved,
    required this.onShare,
    required this.onSave,
    required this.onDelete,
    required this.onView,
    required this.onDone,
  });

  final String title;

  /// Absolute path to the processed output image.
  final String outputPath;
  final int pageCount;
  final int? fileSizeKb;

  /// The creation date. Shown in metadata when the item is from history.
  final DateTime? createdAt;
  final bool isSaved;
  final VoidCallback onShare;
  final VoidCallback onSave;
  final VoidCallback onDelete;
  final VoidCallback onView;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const AppTopBar(title: 'PDF Created', showBack: true),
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

                // Document preview (full-width, 3:4 aspect ratio)
                // Tap opens full-screen preview.
                GestureDetector(
                  onTap: onView,
                  child: _DocumentThumbnail(outputPath: outputPath),
                ),

                // Document title + metadata (centered)
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    title,
                    style: AppTypography.pageTitle,
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 6),
                Center(
                  child: Text(_buildMetadata(), style: AppTypography.caption),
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
            Icons.open_in_full_rounded,
            color: AppColors.textPrimary,
            size: 20,
          ),
          label: 'View',
          onTap: onView,
        ),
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

  /// Builds the metadata string, e.g. "1 page - 245 KB".
  String _buildMetadata() {
    final parts = <String>[];

    parts.add(pageCount == 1 ? '1 page' : '$pageCount pages');

    if (fileSizeKb != null) {
      parts.add('$fileSizeKb KB');
    }

    return parts.join(' \u00B7 ');
  }
}

/// Full-width preview of the processed document image.
///
/// Displays the output image in a 3:4 aspect ratio container with rounded
/// corners, matching the size of the face result's [BeforeAfterSlider].
/// Falls back to [AppPdfBadge] if the image file does not exist.
class _DocumentThumbnail extends StatelessWidget {
  const _DocumentThumbnail({required this.outputPath});

  final String outputPath;

  @override
  Widget build(BuildContext context) {
    final file = File(outputPath);

    if (!file.existsSync()) {
      return const AppPdfBadge();
    }

    return AspectRatio(
      aspectRatio: 3 / 4,
      child: ClipRRect(
        borderRadius: AppRadii.md,
        child: Container(
          color: AppColors.surfaceContainer,
          child: Image.file(
            file,
            fit: BoxFit.contain,
            width: double.infinity,
            height: double.infinity,
            errorBuilder: (_, _, _) => const Center(child: AppPdfBadge()),
          ),
        ),
      ),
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
