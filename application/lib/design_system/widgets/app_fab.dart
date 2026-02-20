import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../tokens/colors.dart';
import '../tokens/gradients.dart';
import '../tokens/shadows.dart';

/// Floating action button matching the v6 Figma FAB component.
///
/// 60px circle, gradient background, FAB shadow, "+" icon.
/// Designed to be placed in a [Stack] positioned at bottom-right.
///
/// Includes a press animation (scale to 0.92 on tap down, spring bounce-back
/// on release) and haptic feedback ([HapticFeedback.mediumImpact]).
class AppFab extends StatefulWidget {
  /// Creates the FAB.
  ///
  /// [onPressed] is called when the FAB is tapped.
  const AppFab({
    required this.onPressed,
    this.icon = const Icon(
      Icons.add_rounded,
      color: AppColors.textPrimary,
      size: 28,
    ),
    super.key,
  });

  /// Tap callback.
  final VoidCallback onPressed;

  /// Icon displayed in the centre. Defaults to a "+" icon.
  final Widget icon;

  @override
  State<AppFab> createState() => _AppFabState();
}

class _AppFabState extends State<AppFab> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;

  /// Target scale when the FAB is pressed.
  static const double _pressedScale = 0.92;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      lowerBound: 0.0,
      upperBound: 1.0,
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: _pressedScale).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails _) {
    _controller.forward();
  }

  void _onTapUp(TapUpDetails _) {
    _bounceBack();
    HapticFeedback.mediumImpact();
    widget.onPressed();
  }

  void _onTapCancel() {
    _bounceBack();
  }

  /// Animates the scale back to 1.0 using a spring simulation via
  /// [SpringDescription].
  void _bounceBack() {
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: child,
          );
        },
        child: Container(
          width: 60,
          height: 60,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: AppGradients.primary,
            boxShadow: AppShadows.fab,
          ),
          alignment: Alignment.center,
          child: widget.icon,
        ),
      ),
    );
  }
}
