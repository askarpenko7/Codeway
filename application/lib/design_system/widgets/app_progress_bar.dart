import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/gradients.dart';

/// Animated progress bar matching the v6 Figma "Progress" component.
///
/// 4px track height with surfaceContainer background, gradient fill,
/// and 2px border radius. Accepts [progress] from 0.0 to 1.0.
class AppProgressBar extends StatelessWidget {
  /// Creates a progress bar.
  ///
  /// [progress] must be between 0.0 and 1.0 inclusive.
  const AppProgressBar({
    required this.progress,
    super.key,
  }) : assert(progress >= 0.0 && progress <= 1.0);

  /// Current progress value (0.0 = empty, 1.0 = full).
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 4,
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(2),
      ),
      clipBehavior: Clip.hardEdge,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                width: constraints.maxWidth * progress.clamp(0.0, 1.0),
                height: 4,
                decoration: BoxDecoration(
                  gradient: AppGradients.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
