import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import 'package:application/app/routes.dart';
import 'package:application/design_system/tokens/tokens.dart';
import 'package:application/design_system/widgets/widgets.dart';
import 'package:application/features/capture/presentation/screens/capture_modal.dart';
import 'package:application/features/history/domain/entities/history_item.dart';
import 'package:application/features/history/presentation/controllers/home_controller.dart';

/// Home screen displaying the processing history list with FAB, empty state,
/// swipe-to-delete, and delete confirmation bottom sheet.
///
/// Matches the v6 Figma "1. Home", "Home - Empty", "Swipe Delete",
/// and "Delete Confirmation" / "Home (item deleted)" screens.
class HomeScreen extends GetView<HomeController> {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            // Main content column
            Column(
              children: [
                const AppTopBar(title: 'ImageFlow'),
                Expanded(
                  child: Obx(() {
                    if (controller.isLoading.value) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      );
                    }

                    if (controller.items.isEmpty) {
                      return _EmptyState(
                        onGetStarted: () => _showCaptureModal(context),
                      );
                    }

                    return _HistoryList(
                      items: controller.items,
                      onItemTap: _onItemTap,
                      onConfirmDismiss: (item) =>
                          _showDeleteConfirmation(context, item),
                    );
                  }),
                ),
              ],
            ),

            // FAB positioned bottom-right
            Positioned(
              right: AppSpacing.lg,
              bottom: AppSpacing.lg,
              child: AppFab(onPressed: () => _showCaptureModal(context)),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Navigation
  // ---------------------------------------------------------------------------

  Future<void> _onItemTap(HistoryItem item) async {
    await Get.toNamed(AppRoutes.historyDetail, arguments: item.id);
    // Refresh items when returning from the detail screen to ensure the list
    // reflects any deletions that occurred while on the detail screen.
    if (Get.isRegistered<HomeController>()) {
      controller.refreshItems();
    }
  }

  void _showCaptureModal(BuildContext context) {
    showAppBottomSheet(
      context,
      child: CaptureModal(
        onCameraTap: () {
          Navigator.of(context).pop();
          Get.toNamed(AppRoutes.camera);
        },
        onGalleryTap: () async {
          Navigator.of(context).pop();
          final picker = ImagePicker();
          final image = await picker.pickImage(source: ImageSource.gallery);
          if (image != null) {
            Get.toNamed(AppRoutes.processing, arguments: image.path);
          }
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Delete confirmation
  // ---------------------------------------------------------------------------

  Future<bool> _showDeleteConfirmation(
    BuildContext context,
    HistoryItem item,
  ) async {
    final confirmed = await showAppBottomSheet<bool>(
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
            onPressed: () {
              HapticFeedback.heavyImpact();
              Navigator.of(context).pop(true);
            },
          ),
          const SizedBox(height: 10),
          AppSecondaryButton(
            label: 'Cancel',
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await controller.deleteItem(item.id);
      if (context.mounted) {
        showAppSnackbar(context, 'Item deleted');
      }
      return true;
    }

    return false;
  }
}

// =============================================================================
// Private sub-widgets
// =============================================================================

/// Empty state shown when there are no history items.
///
/// Matches the v6 Figma "Home - Empty" screen: muted state icon, title,
/// description, and "Get Started" primary button.
class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onGetStarted});

  final VoidCallback onGetStarted;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppStateIcon.muted(
              child: Icon(
                Icons.image_outlined,
                color: AppColors.textSecondary,
                size: 36,
              ),
            ),
            const SizedBox(height: 16),
            const Text('No images yet', style: AppTypography.sheetTitle),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 240),
              child: const Text(
                'Capture a photo or pick from gallery to get started.',
                style: AppTypography.sheetBody,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 28),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 220),
              child: AppPrimaryButton(
                label: 'Get Started',
                onPressed: onGetStarted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Scrollable list of history tiles with swipe-to-delete support.
class _HistoryList extends StatelessWidget {
  const _HistoryList({
    required this.items,
    required this.onItemTap,
    required this.onConfirmDismiss,
  });

  final List<HistoryItem> items;
  final void Function(HistoryItem item) onItemTap;
  final Future<bool> Function(HistoryItem item) onConfirmDismiss;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.sm,
        // Extra bottom padding to avoid FAB overlap.
        bottom: 100,
      ),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = items[index];
        return AppHistoryTile(
          key: ValueKey(item.id),
          title: item.title,
          date: _formatDate(item.createdAt),
          thumbnailPath: item.thumbnailPath,
          heroTag: 'history-thumbnail-${item.id}',
          onTap: () => onItemTap(item),
          confirmDismiss: () => onConfirmDismiss(item),
        );
      },
    );
  }

  /// Formats a [DateTime] as "Jan 14, 2026" matching the Figma design.
  static String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}
