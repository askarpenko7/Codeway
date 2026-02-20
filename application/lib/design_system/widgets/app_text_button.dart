import 'package:flutter/material.dart';

import '../tokens/typography.dart';

/// Text-only button matching the v6 Figma "Text" button component.
///
/// 44px height, no background, 15px/600 textSecondary colour.
class AppTextButton extends StatelessWidget {
  /// Creates a text button.
  const AppTextButton({
    required this.label,
    this.onPressed,
    super.key,
  });

  /// Button text.
  final String label;

  /// Tap callback.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: 44,
        child: Center(
          child: Text(
            label,
            style: AppTypography.textButton,
          ),
        ),
      ),
    );
  }
}
