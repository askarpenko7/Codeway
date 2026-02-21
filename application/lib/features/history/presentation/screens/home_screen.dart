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
    final homeController = controller;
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
                    if (homeController.isLoading.value) {
                      _log('build -> loading');
                      return const _LoadingSkeleton();
                    }

                    // Read a stable snapshot/count inside Obx so branch
                    // selection reliably reacts to deletions.
                    final itemCount = homeController.items.length;
                    final itemsSnapshot = List<HistoryItem>.unmodifiable(
                      homeController.items,
                    );
                    _log(
                      'build -> itemCount=$itemCount, '
                      'ids=${itemsSnapshot.map((e) => e.id).join(',')}',
                    );

                    if (itemCount == 0) {
                      _log('build -> rendering empty state');
                      return _EmptyState(
                        onGetStarted: () => _showCaptureModal(context),
                      );
                    }

                    _log('build -> rendering history list');
                    return _HistoryList(
                      items: itemsSnapshot,
                      onItemTap: (item) => _onItemTap(homeController, item),
                      onConfirmDismiss: (item) =>
                          _showDeleteConfirmation(context, item),
                      onItemDismissed: (item) =>
                          _handleItemDismissed(homeController, context, item),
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

  Future<void> _onItemTap(HomeController homeController, HistoryItem item) async {
    _log('onItemTap -> id=${item.id}');
    await Get.toNamed(AppRoutes.historyDetail, arguments: item.id);
    // Refresh items when returning from the detail screen to ensure the list
    // reflects any deletions that occurred while on the detail screen.
    if (Get.isRegistered<HomeController>()) {
      _log('onItemTap return -> refreshItems');
      homeController.refreshItems();
    }
  }

  void _showCaptureModal(BuildContext context) {
    final rootNav = Navigator.of(context, rootNavigator: true);
    showAppBottomSheet(
      context,
      child: CaptureModal(
        onCameraTap: () {
          rootNav.pop();
          Get.toNamed(AppRoutes.camera);
        },
        onGalleryTap: () async {
          rootNav.pop();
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

  /// Shows a delete confirmation bottom sheet.
  ///
  /// Returns `true` if the user confirmed deletion, `false` otherwise.
  /// This method **only** handles user confirmation; the actual data deletion
  /// must be performed separately in [_handleItemDismissed] which runs after
  /// the [Dismissible] animation completes. This separation avoids a race
  /// condition where modifying the reactive [items] list inside
  /// [Dismissible.confirmDismiss] triggers an [Obx] rebuild that tears down
  /// the [Dismissible] mid-lifecycle.
  Future<bool> _showDeleteConfirmation(
    BuildContext context,
    HistoryItem item,
  ) async {
    _log('showDeleteConfirmation -> id=${item.id}');
    // Use rootNavigator to match showModalBottomSheet's default
    // useRootNavigator: true. Without this, Navigator.of(context) may find
    // GetX's nested navigator instead of the root navigator, causing pop()
    // to dismiss the wrong route and returning null instead of true.
    final rootNav = Navigator.of(context, rootNavigator: true);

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
              rootNav.pop(true);
            },
          ),
          const SizedBox(height: 10),
          AppSecondaryButton(
            label: 'Cancel',
            onPressed: () => rootNav.pop(false),
          ),
        ],
      ),
    );

    _log('showDeleteConfirmation result -> id=${item.id}, confirmed=$confirmed');
    return confirmed == true;
  }

  /// Called after the [Dismissible] animation finishes (the tile has been
  /// swiped off-screen). Persists the deletion to the repository, removes
  /// associated files, and shows a confirmation snackbar.
  ///
  /// This is invoked from a [VoidCallback] (Dismissible.onDismissed) so the
  /// returned Future is fire-and-forget. Any errors must be caught here to
  /// prevent unhandled async exceptions from silently aborting the deletion.
  Future<void> _handleItemDismissed(
    HomeController homeController,
    BuildContext context,
    HistoryItem item,
  ) async {
    _log('onItemDismissed -> id=${item.id}');
    try {
      await homeController.deleteItem(item.id);
    } catch (_) {
      // Deletion errors are already handled inside deleteItem. This
      // catch prevents unhandled exceptions from propagating as
      // fire-and-forget futures.
    }
    if (context.mounted) {
      showAppSnackbar(context, 'Item deleted');
    }
    _log(
      'onItemDismissed complete -> id=${item.id}, '
      'controllerCount=${homeController.items.length}',
    );
  }

  void _log(String message) {
    debugPrint('[HomeScreen] $message');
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
    required this.onItemDismissed,
  });

  final List<HistoryItem> items;
  final void Function(HistoryItem item) onItemTap;
  final Future<bool> Function(HistoryItem item) onConfirmDismiss;
  final void Function(HistoryItem item) onItemDismissed;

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
          onDismissed: () => onItemDismissed(item),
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

// =============================================================================
// Loading skeleton
// =============================================================================

/// Skeleton placeholder shown while history items are loading from Hive.
///
/// Displays 4 pulsing skeleton tiles that match the shape and layout of
/// [AppHistoryTile], giving users immediate visual feedback on cold start.
class _LoadingSkeleton extends StatefulWidget {
  const _LoadingSkeleton();

  @override
  State<_LoadingSkeleton> createState() => _LoadingSkeletonState();
}

class _LoadingSkeletonState extends State<_LoadingSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _opacity = Tween<double>(
      begin: 0.3,
      end: 0.7,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _opacity,
      builder: (context, child) {
        return Opacity(opacity: _opacity.value, child: child);
      },
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.only(
          left: AppSpacing.lg,
          right: AppSpacing.lg,
          top: AppSpacing.sm,
          bottom: 100,
        ),
        itemCount: 4,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, _) => const _SkeletonTile(),
      ),
    );
  }
}

/// A single skeleton tile matching the dimensions and shape of [AppHistoryTile].
///
/// Layout: 48x48 rounded thumbnail placeholder, two text-line placeholders
/// (title + date), and a trailing chevron-sized placeholder -- all using
/// [AppColors.surfaceContainer] on an [AppColors.surface] background.
class _SkeletonTile extends StatelessWidget {
  const _SkeletonTile();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadii.md,
      ),
      child: Row(
        children: [
          // Thumbnail placeholder
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: AppRadii.xs,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          // Title + date placeholders
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 120,
                  height: 14,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainer,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: 80,
                  height: 12,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainer,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
          // Chevron placeholder
          Container(
            width: 20,
            height: 20,
            decoration: const BoxDecoration(
              color: AppColors.surfaceContainer,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }
}
