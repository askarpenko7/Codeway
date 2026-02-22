import 'dart:io';
import 'dart:ui';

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
/// - Document thumbnail preview with fullscreen expand button to open PDF
/// - Document title (22px/700)
/// - Metadata line ("1 page - {size} KB" or "1 page - {size} KB - {date}")
/// - [AppActionBar] with View Text, Share, Save, and Delete actions
/// - "Done" primary button (only for new results)
class DocumentResultScreen extends GetView<DocumentResultController> {
  const DocumentResultScreen({super.key});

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

              return _DocumentResultLayout(
                title: controller.title.value,
                outputPath: result.outputPath,
                pageCount: controller.pageCount,
                fileSizeKb: controller.fileSizeKb,
                createdAt: controller.isSaved.value
                    ? controller.createdAt.value
                    : null,
                isSaved: controller.isSaved.value,
                hasExtractedText: controller.extractedText.isNotEmpty,
                hasPdf: controller.hasPdf,
                onBack: () => _handleBackAttempt(context),
                onViewText: controller.viewText,
                onOpenPdf: controller.openPdf,
                onShare: controller.shareItem,
                onSave: () => _handleSave(context),
                onDelete: () => _showDeleteConfirmation(context),
                onDone: controller.saveToHistory,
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
/// Matches the v6 Figma "Document Result" centered layout: document thumbnail
/// with expand button, title, metadata, action bar, optional "Done" button.
class _DocumentResultLayout extends StatelessWidget {
  const _DocumentResultLayout({
    required this.title,
    required this.outputPath,
    required this.pageCount,
    this.fileSizeKb,
    this.createdAt,
    required this.isSaved,
    required this.hasExtractedText,
    required this.hasPdf,
    required this.onBack,
    required this.onViewText,
    required this.onOpenPdf,
    required this.onShare,
    required this.onSave,
    required this.onDelete,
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
  final bool hasExtractedText;
  final bool hasPdf;
  final VoidCallback onBack;
  final VoidCallback onViewText;
  final VoidCallback onOpenPdf;
  final VoidCallback onShare;
  final VoidCallback onSave;
  final VoidCallback onDelete;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppTopBar(title: 'PDF Created', showBack: true, onBack: onBack),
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

                // Document preview with expand button to open PDF
                _DocumentThumbnailWithExpand(
                  outputPath: outputPath,
                  hasPdf: hasPdf,
                  onOpenPdf: onOpenPdf,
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
        // View Text -- only shown when extracted text is available
        if (hasExtractedText)
          ActionBarItem(
            icon: const Icon(
              Icons.article_outlined,
              color: AppColors.textPrimary,
              size: 20,
            ),
            label: 'View Text',
            onTap: onViewText,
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

/// Full-width preview of the processed document image with an expand button
/// overlaid at the bottom-right corner.
///
/// Tapping the expand button opens the PDF in the system document viewer.
/// Falls back to [AppPdfBadge] if the image file does not exist.
class _DocumentThumbnailWithExpand extends StatelessWidget {
  const _DocumentThumbnailWithExpand({
    required this.outputPath,
    required this.hasPdf,
    required this.onOpenPdf,
  });

  final String outputPath;
  final bool hasPdf;
  final VoidCallback onOpenPdf;

  @override
  Widget build(BuildContext context) {
    final file = File(outputPath);

    if (!file.existsSync()) {
      return const AppPdfBadge();
    }

    return GestureDetector(
      onTap: hasPdf ? onOpenPdf : null,
      child: AspectRatio(
        aspectRatio: 3 / 4,
        child: ClipRRect(
          borderRadius: AppRadii.md,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Container(
                color: AppColors.surfaceContainer,
                child: Image.file(
                  file,
                  fit: BoxFit.contain,
                  width: double.infinity,
                  height: double.infinity,
                  errorBuilder:
                      (_, _, _) => const Center(child: AppPdfBadge()),
                ),
              ),
              // Expand button (bottom-right) -- opens PDF in system viewer
              if (hasPdf)
                Positioned(
                  bottom: 12,
                  right: 12,
                  child: ClipOval(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0x80000000),
                        ),
                        child: const Icon(
                          Icons.fullscreen_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
