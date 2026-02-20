import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:application/app/routes.dart';
import 'package:application/design_system/tokens/tokens.dart';
import 'package:application/design_system/widgets/widgets.dart';
import 'package:application/features/history/domain/entities/history_item.dart';
import 'package:application/features/history/domain/enums/processing_type.dart';
import 'package:application/features/history/presentation/controllers/history_detail_controller.dart';

/// History Detail screen that renders differently based on [HistoryItem.type].
///
/// - **Face:** AppTopBar "Face Result" with back, date label, image display
///   (placeholder for Before/After slider from M8), action bar.
/// - **Document:** AppTopBar "PDF Created" with back, centered PDF badge,
///   document title, metadata, action bar, "Open PDF" primary button.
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
              ),
            ProcessingType.document => _DocumentDetailLayout(
                item: item,
                onShare: controller.shareItem,
                onSave: () => _handleSave(context),
                onDelete: () => _showDeleteConfirmation(context),
                onOpenPdf: controller.openPdf,
              ),
          };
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
              child: AppPrimaryButton(
                label: 'Go Back',
                onPressed: onGoBack,
              ),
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
/// Matches Figma "Face Result (from history)": top bar, date, image container
/// (placeholder for Before/After slider from M8), action bar.
class _FaceDetailLayout extends StatelessWidget {
  const _FaceDetailLayout({
    required this.item,
    required this.onShare,
    required this.onSave,
    required this.onDelete,
  });

  final HistoryItem item;
  final VoidCallback onShare;
  final VoidCallback onSave;
  final VoidCallback onDelete;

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
                // Date label
                Text(_formatDate(item.createdAt), style: AppTypography.caption),
                const SizedBox(height: 10),

                // Image container (placeholder for Before/After slider from M8)
                Expanded(child: _ImageContainer(item: item)),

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
          icon: const Icon(Icons.share_outlined, color: AppColors.textPrimary, size: 20),
          label: 'Share',
          onTap: onShare,
        ),
        ActionBarItem(
          icon: const Icon(Icons.download_outlined, color: AppColors.textPrimary, size: 20),
          label: 'Save',
          onTap: onSave,
        ),
        ActionBarItem(
          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
          label: 'Delete',
          isDestructive: true,
          onTap: onDelete,
        ),
      ],
    );
  }
}

/// Image display container with rounded corners.
///
/// Shows the output image if available, otherwise falls back to the input
/// image. In M8 this will be replaced by the Before/After comparison slider.
class _ImageContainer extends StatelessWidget {
  const _ImageContainer({required this.item});

  final HistoryItem item;

  @override
  Widget build(BuildContext context) {
    final imagePath = item.outputImagePath ?? item.inputImagePath;
    final file = File(imagePath);

    return ClipRRect(
      borderRadius: AppRadii.md,
      child: Container(
        width: double.infinity,
        color: AppColors.surfaceContainer,
        child: file.existsSync()
            ? Image.file(file, fit: BoxFit.cover)
            : const Center(
                child: Icon(
                  Icons.image_outlined,
                  color: AppColors.textSecondary,
                  size: 48,
                ),
              ),
      ),
    );
  }
}

// =============================================================================
// Document detail layout
// =============================================================================

/// Layout for document-type history items.
///
/// Matches Figma "Document Result (from history)": top bar, centered content
/// with PDF badge, document title, metadata, action bar, "Open PDF" button.
class _DocumentDetailLayout extends StatelessWidget {
  const _DocumentDetailLayout({
    required this.item,
    required this.onShare,
    required this.onSave,
    required this.onDelete,
    required this.onOpenPdf,
  });

  final HistoryItem item;
  final VoidCallback onShare;
  final VoidCallback onSave;
  final VoidCallback onDelete;
  final VoidCallback onOpenPdf;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const AppTopBar(title: 'PDF Created', showBack: true),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              children: [
                // Top flex spacer
                const Spacer(),

                // PDF badge
                const AppPdfBadge(),
                const SizedBox(height: 20),

                // Document title
                Text(
                  item.title,
                  style: AppTypography.pageTitle,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),

                // Metadata line: "1 page - 245 KB - Jan 14, 2026"
                Text(_buildMetadata(item), style: AppTypography.caption),
                const SizedBox(height: 28),

                // Action bar
                _buildActionBar(),

                // Bottom flex spacer
                const Spacer(),

                // "Open PDF" primary button
                AppPrimaryButton(
                  label: 'Open PDF',
                  onPressed: item.pdfPath != null ? onOpenPdf : null,
                ),
                const SizedBox(height: 32),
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
          icon: const Icon(Icons.share_outlined, color: AppColors.textPrimary, size: 20),
          label: 'Share',
          onTap: onShare,
        ),
        ActionBarItem(
          icon: const Icon(Icons.download_outlined, color: AppColors.textPrimary, size: 20),
          label: 'Save',
          onTap: onSave,
        ),
        ActionBarItem(
          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
          label: 'Delete',
          isDestructive: true,
          onTap: onDelete,
        ),
      ],
    );
  }

  /// Builds the metadata string, e.g. "1 page - 245 KB - Jan 14, 2026".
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

    // Date
    parts.add(_formatDate(item.createdAt));

    return parts.join(' \u00B7 ');
  }
}

// =============================================================================
// Shared helpers
// =============================================================================

/// Formats a [DateTime] as "Jan 14, 2026" matching the Figma design.
String _formatDate(DateTime date) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${months[date.month - 1]} ${date.day}, ${date.year}';
}
