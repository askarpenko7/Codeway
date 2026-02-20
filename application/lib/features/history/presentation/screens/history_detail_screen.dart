import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:application/app/routes.dart';
import 'package:application/core/utils/date_formatter.dart';
import 'package:application/design_system/tokens/tokens.dart';
import 'package:application/design_system/widgets/widgets.dart';
import 'package:application/features/history/domain/entities/history_item.dart';
import 'package:application/features/history/domain/enums/processing_type.dart';
import 'package:application/features/history/presentation/controllers/history_detail_controller.dart';

/// History Detail screen that renders differently based on [HistoryItem.type].
///
/// - **Face:** AppTopBar "Face Result" with back, date label, image display
///   with expand button, action bar.
/// - **Document:** AppTopBar "PDF Created" with back, document thumbnail with
///   expand button (opens PDF), document title, metadata, action bar with
///   View Text button (opens full-screen text viewer).
///
/// Matches the v6 Figma "Face Result (from history)" and
/// "Document Result (from history)" screens.
class HistoryDetailScreen extends GetView<HistoryDetailController> {
  const HistoryDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          final item = controller.item.value;
          if (item == null) {
            return _NotFoundState(onGoBack: () => Get.back());
          }

          return switch (item.type) {
            ProcessingType.face => _FaceDetailLayout(
              item: item,
              onShare: controller.shareItem,
              onSave: () => _handleSave(context),
              onDelete: () => _showDeleteConfirmation(context),
              onExpand: () => _navigateToPreview(item),
            ),
            ProcessingType.document => _DocumentDetailLayout(
              item: item,
              onShare: controller.shareItem,
              onSave: () => _handleSave(context),
              onDelete: () => _showDeleteConfirmation(context),
              onViewText: controller.viewText,
              onOpenPdf: controller.openPdf,
            ),
          };
        }),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Navigation
  // ---------------------------------------------------------------------------

  void _navigateToPreview(HistoryItem item) {
    final displayPath = item.outputImagePath ?? item.inputImagePath;

    // Guard: do not navigate if the image file does not exist.
    if (!File(displayPath).existsSync()) return;

    Get.toNamed(
      AppRoutes.fullScreenPreview,
      arguments: <String, dynamic>{
        'inputPath': item.inputImagePath,
        'outputPath': displayPath,
        'hideToggle': true,
      },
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
                // Use a post-frame callback so the snackbar shows on the
                // home screen's scaffold rather than the dismissed detail one.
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
}

// =============================================================================
// Private sub-widgets
// =============================================================================

/// Shown when the item could not be found (e.g. it was deleted externally).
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
            const Text('Item not found', style: AppTypography.sheetTitle),
            const SizedBox(height: 6),
            const Text(
              'This item may have been deleted.',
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

// =============================================================================
// Face detail layout
// =============================================================================

/// Layout for face-type history items.
///
/// Matches Figma "Face Result (from history)": top bar, date,
/// processed image with expand button, action bar.
class _FaceDetailLayout extends StatelessWidget {
  const _FaceDetailLayout({
    required this.item,
    required this.onShare,
    required this.onSave,
    required this.onDelete,
    required this.onExpand,
  });

  final HistoryItem item;
  final VoidCallback onShare;
  final VoidCallback onSave;
  final VoidCallback onDelete;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    final displayPath = item.outputImagePath ?? item.inputImagePath;

    return Column(
      children: [
        const AppTopBar(title: 'Face Result', showBack: true),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Date label (locale-aware with time)
                Text(
                  DateFormatter.dateAndTime(item.createdAt),
                  style: AppTypography.caption,
                ),
                const SizedBox(height: 10),

                // Processed output image with expand button
                // Tap image or expand button for full-screen preview.
                GestureDetector(
                  onTap: onExpand,
                  child: AspectRatio(
                    aspectRatio: 3 / 4,
                    child: ClipRRect(
                      borderRadius: AppRadii.md,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.file(
                            File(displayPath),
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const ColoredBox(
                              color: AppColors.surfaceContainer,
                              child: SizedBox.expand(),
                            ),
                          ),
                          // Expand button (bottom-right)
                          Positioned(
                            bottom: 12,
                            right: 12,
                            child: GestureDetector(
                              onTap: onExpand,
                              child: ClipOval(
                                child: BackdropFilter(
                                  filter: ImageFilter.blur(
                                    sigmaX: 8,
                                    sigmaY: 8,
                                  ),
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
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Action bar
                _buildActionBar(),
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

// =============================================================================
// Document detail layout
// =============================================================================

/// Layout for document-type history items.
///
/// Matches Figma "Document Result (from history)": top bar, date, document
/// thumbnail with expand button (opens PDF), title, metadata, action bar
/// with View Text button.
class _DocumentDetailLayout extends StatelessWidget {
  const _DocumentDetailLayout({
    required this.item,
    required this.onShare,
    required this.onSave,
    required this.onDelete,
    required this.onViewText,
    required this.onOpenPdf,
  });

  final HistoryItem item;
  final VoidCallback onShare;
  final VoidCallback onSave;
  final VoidCallback onDelete;
  final VoidCallback onViewText;
  final VoidCallback onOpenPdf;

  String get _extractedText =>
      item.metadata?['recognizedText'] as String? ?? '';

  @override
  Widget build(BuildContext context) {
    final displayPath = item.outputImagePath ?? item.inputImagePath;

    return Column(
      children: [
        const AppTopBar(title: 'PDF Created', showBack: true),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Date label
                Text(
                  DateFormatter.dateAndTime(item.createdAt),
                  style: AppTypography.caption,
                ),
                const SizedBox(height: 10),

                // Document preview with expand button (opens PDF)
                _DocumentThumbnailWithExpand(
                  outputPath: displayPath,
                  hasPdf: item.pdfPath != null,
                  onOpenPdf: onOpenPdf,
                ),

                // Document title + metadata (centered)
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    item.title,
                    style: AppTypography.pageTitle,
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 6),
                Center(
                  child: Text(
                    _buildMetadata(item),
                    style: AppTypography.caption,
                  ),
                ),

                // Action bar
                _buildActionBar(),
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
        if (_extractedText.isNotEmpty)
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
  static String _buildMetadata(HistoryItem item) {
    final parts = <String>[];

    // Page count from metadata if available, default "1 page"
    final pageCount = item.metadata?['pageCount'] as int? ?? 1;
    parts.add(pageCount == 1 ? '1 page' : '$pageCount pages');

    // File size
    if (item.fileSizeBytes != null) {
      final kb = (item.fileSizeBytes! / 1024).round();
      parts.add('$kb KB');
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

    return AspectRatio(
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
                errorBuilder: (_, _, _) => const Center(child: AppPdfBadge()),
              ),
            ),
            // Expand button (bottom-right) -- opens PDF in system viewer
            if (hasPdf)
              Positioned(
                bottom: 12,
                right: 12,
                child: GestureDetector(
                  onTap: onOpenPdf,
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
              ),
          ],
        ),
      ),
    );
  }
}
