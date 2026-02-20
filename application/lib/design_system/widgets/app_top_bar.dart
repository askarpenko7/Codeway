import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/typography.dart';

/// Top navigation bar with optional back button, title, and trailing action.
///
/// Matches the v6 Figma "Top Bar" component variants:
/// - Title only
/// - Back + Title
/// - Back + Title + Action
class AppTopBar extends StatelessWidget {
  /// Creates a top bar.
  ///
  /// [title] is displayed as the page heading (22px / w700).
  /// When [showBack] is true a 36px circle back button is rendered.
  /// [onBack] defaults to `Navigator.pop` when not provided.
  /// [trailing] is an optional widget placed at the end of the bar.
  const AppTopBar({
    required this.title,
    this.showBack = false,
    this.onBack,
    this.trailing,
    super.key,
  });

  /// The page title text.
  final String title;

  /// Whether to show the back button.
  final bool showBack;

  /// Callback when the back button is tapped.
  /// Falls back to `Navigator.of(context).pop()`.
  final VoidCallback? onBack;

  /// Optional trailing action widget (e.g. an icon button).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 24, right: 24, top: 8, bottom: 12),
      child: Row(
        children: [
          if (showBack) ...[
            _BackButton(onTap: onBack ?? () => Navigator.of(context).pop()),
            const SizedBox(width: 14),
          ],
          Expanded(
            child: Text(
              title,
              style: AppTypography.pageTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// 36px circle back button with translucent background and chevron icon.
class _BackButton extends StatelessWidget {
  const _BackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 36,
        height: 36,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Color(0x0FFFFFFF), // rgba(255,255,255,0.06)
        ),
        alignment: Alignment.center,
        child: const Icon(
          Icons.chevron_left_rounded,
          color: AppColors.textPrimary,
          size: 24,
        ),
      ),
    );
  }
}
