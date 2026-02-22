import 'dart:io';

import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/radii.dart';
import '../tokens/spacing.dart';
import '../tokens/typography.dart';

/// History list tile matching the v6 Figma "History Tile" component.
///
/// Row with 48x48 rounded-xs thumbnail, title + date column, and trailing
/// chevron. Surface background with rounded-md corners.
///
/// Supports [onTap] for navigation and [confirmDismiss] + [onDismissed] for
/// swipe-to-delete.
class AppHistoryTile extends StatelessWidget {
  /// Creates a history tile.
  const AppHistoryTile({
    required this.title,
    required this.date,
    this.thumbnailPath,
    this.heroTag,
    this.onTap,
    this.confirmDismiss,
    this.onDismissed,
    super.key,
  });

  /// Primary title (e.g. "Face Processed").
  final String title;

  /// Date string (e.g. "Jan 14, 2026").
  final String date;

  /// Optional file path for the thumbnail image.
  final String? thumbnailPath;

  /// Optional hero tag for shared-element transition to the detail screen.
  final String? heroTag;

  /// Called when the tile is tapped.
  final VoidCallback? onTap;

  /// Called when the tile is swiped to confirm dismissal.
  ///
  /// Must return `true` to allow the dismiss or `false` to cancel and slide
  /// the tile back into place. When `null`, swipe-to-delete is disabled.
  ///
  /// **Important:** This callback should only perform user confirmation (e.g.
  /// show a dialog). The actual data deletion should be done in [onDismissed],
  /// which fires after the dismiss animation completes.
  final Future<bool> Function()? confirmDismiss;

  /// Called after the dismiss animation completes (i.e. the user confirmed
  /// and the tile has been animated off-screen).
  ///
  /// Use this to persist the deletion (e.g. remove from database, update
  /// reactive state). Performing the deletion here rather than in
  /// [confirmDismiss] avoids race conditions between the dismiss animation
  /// and reactive widget rebuilds.
  final VoidCallback? onDismissed;

  @override
  Widget build(BuildContext context) {
    final tile = GestureDetector(
      onTap: onTap,
      child: Container(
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
            // Thumbnail
            _buildHeroThumbnail(),
            const SizedBox(width: AppSpacing.md),
            // Title + date
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: AppTypography.tileTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(date, style: AppTypography.tileDate),
                ],
              ),
            ),
            // Chevron
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
              size: 20,
            ),
          ],
        ),
      ),
    );

    if (confirmDismiss == null) return tile;

    return Dismissible(
      key: key ?? ValueKey('$title-$date'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => confirmDismiss!(),
      onDismissed: onDismissed != null ? (_) => onDismissed!() : null,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: AppRadii.md,
        ),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: Colors.white,
          size: 24,
        ),
      ),
      child: tile,
    );
  }

  Widget _buildHeroThumbnail() {
    final thumbnail = ClipRRect(
      borderRadius: AppRadii.xs,
      child: SizedBox(width: 48, height: 48, child: _buildThumbnail()),
    );
    if (heroTag != null) {
      return Hero(
        tag: heroTag!,
        transitionOnUserGestures: true,
        child: thumbnail,
      );
    }
    return thumbnail;
  }

  Widget _buildThumbnail() {
    if (thumbnailPath != null && thumbnailPath!.isNotEmpty) {
      return Image.file(
        File(thumbnailPath!),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _placeholderThumbnail(),
      );
    }
    return _placeholderThumbnail();
  }

  Widget _placeholderThumbnail() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment(-1, -1),
          end: Alignment(1, 1),
          colors: [AppColors.primaryDark, AppColors.primaryLight],
        ),
      ),
    );
  }
}
