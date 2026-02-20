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

          final layout = switch (item.type) {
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
              onView: () => _navigateToDocumentPreview(item),
            ),
          };

          return Stack(
            children: [
              layout,
              if (controller.isSharing.value) const _SharingOverlay(),
            ],
          );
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

  void _navigateToDocumentPreview(HistoryItem item) {
    final displayPath = item.outputImagePath ?? item.inputImagePath;

    if (!File(displayPath).existsSync()) return;

    Get.toNamed(
      AppRoutes.fullScreenPreview,
      arguments: <String, dynamic>{
        'inputPath': displayPath,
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
/// [BeforeAfterSlider] with expand button, action bar.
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
/// Matches Figma "Document Result (from history)": top bar, centered content
/// with document thumbnail, title, metadata, action bar (Share, Save, View,
/// Delete).
class _DocumentDetailLayout extends StatelessWidget {
  const _DocumentDetailLayout({
    required this.item,
    required this.onShare,
    required this.onSave,
    required this.onDelete,
    required this.onView,
  });

  final HistoryItem item;
  final VoidCallback onShare;
  final VoidCallback onSave;
  final VoidCallback onDelete;
  final VoidCallback onView;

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

                // Document preview (full-width, 3:4 aspect ratio)
                // Tap opens full-screen preview.
                GestureDetector(
                  onTap: onView,
                  child: _DocumentThumbnail(outputPath: displayPath),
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
