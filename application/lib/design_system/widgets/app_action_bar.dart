import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/typography.dart';

/// Data model for a single action in [AppActionBar].
class ActionBarItem {
  /// Creates an action bar item.
  const ActionBarItem({
    required this.icon,
    required this.label,
    this.onTap,
    this.isDestructive = false,
  });

  /// The icon widget (typically an [Icon]).
  final Widget icon;

  /// Label text shown below the icon.
  final String label;

  /// Called when the action is tapped.
  final VoidCallback? onTap;

  /// When `true`, uses error colour for the label.
  final bool isDestructive;
}

/// Horizontal action bar matching the v6 Figma "Action Bar" component.
///
/// Renders a row of [ActionBarItem]s. Each item is a 44px circle icon
/// on surface background + 11px label below.
///
/// Typically used with Share, Save, and Delete items.
class AppActionBar extends StatelessWidget {
  /// Creates an action bar.
  const AppActionBar({
    required this.items,
    super.key,
  });

  /// The action items to display.
  final List<ActionBarItem> items;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: items.map((item) => _ActionItemWidget(item: item)).toList(),
      ),
    );
  }
}

class _ActionItemWidget extends StatelessWidget {
  const _ActionItemWidget({required this.item});

  final ActionBarItem item;

  @override
  Widget build(BuildContext context) {
    final labelColor =
        item.isDestructive ? AppColors.error : AppColors.textSecondary;

    return GestureDetector(
      onTap: item.onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 72,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.surface,
                ),
                alignment: Alignment.center,
                child: item.icon,
              ),
              const SizedBox(height: 6),
              Text(
                item.label,
                style: AppTypography.smallLabel.copyWith(color: labelColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
