import 'dart:ui';

import 'package:flutter/material.dart';

import 'package:application/design_system/tokens/tokens.dart';

/// Overlay that draws semi-transparent rounded rectangles over detected face
/// bounding boxes on top of the camera preview.
///
/// The [faceRects] list should contain rectangles already transformed to
/// the widget's local coordinate space (screen-space). Coordinate mapping
/// from camera sensor space to screen space is handled by the caller.
class DetectionOverlay extends StatelessWidget {
  const DetectionOverlay({super.key, required this.faceRects});

  /// Face bounding boxes in screen coordinates.
  final List<Rect> faceRects;

  @override
  Widget build(BuildContext context) {
    if (faceRects.isEmpty) return const SizedBox.shrink();

    return CustomPaint(
      painter: _FaceBoxPainter(faceRects: faceRects),
      size: Size.infinite,
    );
  }
}

/// CustomPainter that draws semi-transparent primary-colored rounded
/// rectangles around detected faces.
///
/// Each bounding box is drawn with:
/// - A semi-transparent primary fill (20% opacity).
/// - A primary-colored stroke border (2px).
/// - Rounded corners (8px radius).
class _FaceBoxPainter extends CustomPainter {
  _FaceBoxPainter({required this.faceRects});

  final List<Rect> faceRects;

  @override
  void paint(Canvas canvas, Size size) {
    final fillPaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.2)
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    const radius = Radius.circular(8.0);

    for (final rect in faceRects) {
      final rRect = RRect.fromRectAndRadius(rect, radius);
      canvas.drawRRect(rRect, fillPaint);
      canvas.drawRRect(rRect, strokePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _FaceBoxPainter oldDelegate) {
    // Repaint whenever the list reference changes. Since we receive a new
    // list from each detection cycle, a reference comparison is sufficient.
    return !identical(faceRects, oldDelegate.faceRects);
  }
}
