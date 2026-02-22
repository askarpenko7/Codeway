import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../tokens/colors.dart';
import '../tokens/radii.dart';
import '../tokens/shadows.dart';

/// Before/After comparison slider matching the v6 Figma design.
///
/// Displays two images (original and processed) stacked on top of each other
/// with a draggable vertical divider. The "after" (processed) image is shown
/// on the **left** side of the divider, "before" (original) on the **right**,
/// matching the Figma `clip-path: inset(0 45% 0 0)` pattern.
///
/// Features:
/// - 3:4 aspect ratio container with 16dp border radius
/// - 3px white vertical divider line
/// - 36px circle drag handle with left/right chevron arrows
/// - Expand icon button (36px, semi-transparent with blur) in bottom-right
///
/// This is a [StatefulWidget] because it tracks the slider drag position
/// internally using GetX reactive state (no setState).
class BeforeAfterSlider extends StatefulWidget {
  /// Creates a before/after comparison slider.
  ///
  /// [beforeImagePath] is the file path to the original (unprocessed) image.
  /// [afterImagePath] is the file path to the processed image.
  /// [onExpandTap] is called when the expand icon button is tapped.
  const BeforeAfterSlider({
    required this.beforeImagePath,
    required this.afterImagePath,
    this.onExpandTap,
    this.initialPosition = 0.55,
    super.key,
  });

  /// File path to the original (before) image.
  final String beforeImagePath;

  /// File path to the processed (after) image.
  final String afterImagePath;

  /// Called when the expand icon button in the bottom-right corner is tapped.
  final VoidCallback? onExpandTap;

  /// Initial slider position from 0.0 (fully left) to 1.0 (fully right).
  /// Defaults to 0.55, matching the Figma design.
  final double initialPosition;

  @override
  State<BeforeAfterSlider> createState() => _BeforeAfterSliderState();
}

class _BeforeAfterSliderState extends State<BeforeAfterSlider> {
  late final RxDouble _sliderPosition;

  /// The image aspect ratio (width / height), resolved asynchronously.
  final Rx<double?> _imageAspectRatio = Rx<double?>(null);

  @override
  void initState() {
    super.initState();
    _sliderPosition = widget.initialPosition.clamp(0.0, 1.0).obs;
    _resolveImageAspectRatio();
  }

  @override
  void didUpdateWidget(BeforeAfterSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.beforeImagePath != widget.beforeImagePath) {
      _imageAspectRatio.value = null;
      _resolveImageAspectRatio();
    }
  }

  @override
  void dispose() {
    _sliderPosition.close();
    _imageAspectRatio.close();
    super.dispose();
  }

  Future<void> _resolveImageAspectRatio() async {
    final file = File(widget.beforeImagePath);
    if (!await file.exists()) return;
    final bytes = await file.readAsBytes();
    final codec = await instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final image = frame.image;
    if (!mounted) {
      image.dispose();
      codec.dispose();
      return;
    }
    _imageAspectRatio.value = image.width / image.height;
    image.dispose();
    codec.dispose();
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details, double maxWidth) {
    _sliderPosition.value =
        (_sliderPosition.value + details.delta.dx / maxWidth).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    // Use LayoutBuilder to compute the exact image display size within
    // the available space (contain-fit logic), then size the container to
    // match the photo dimensions exactly — no background visible.
    return LayoutBuilder(
      builder: (context, constraints) => Obx(() {
        final aspectRatio = _imageAspectRatio.value;
        if (aspectRatio == null) return const SizedBox.shrink();
        final sliderPosition = _sliderPosition.value;

        final maxW = constraints.maxWidth;
        final maxH = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : maxW / aspectRatio;

        // Contain-fit: pick the dimension that fits, compute the other.
        double displayW, displayH;
        if (maxW / maxH > aspectRatio) {
          // Available space is wider than image — height-limited.
          displayH = maxH;
          displayW = maxH * aspectRatio;
        } else {
          // Available space is taller than image — width-limited.
          displayW = maxW;
          displayH = maxW / aspectRatio;
        }

        final sliderX = displayW * sliderPosition;

        return Center(
          child: ClipRRect(
            borderRadius: AppRadii.md,
            child: SizedBox(
              width: displayW,
              height: displayH,
              child: GestureDetector(
                onHorizontalDragUpdate: (details) =>
                    _onHorizontalDragUpdate(details, displayW),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // ── Before (original) layer ──
                    _ImageLayer(imagePath: widget.beforeImagePath),

                    // ── After (processed) layer -- clipped to slider ──
                    ClipRect(
                      clipper: _LeftClipClipper(sliderX),
                      child: _ImageLayer(imagePath: widget.afterImagePath),
                    ),

                    // ── Vertical divider line (3px white) ──
                    Positioned(
                      left: sliderX - 1.5,
                      top: 0,
                      bottom: 0,
                      width: 3,
                      child: const ColoredBox(color: Colors.white),
                    ),

                    // ── Drag handle (36px circle, centered on line) ──
                    Positioned(
                      left: sliderX - _handleSize / 2,
                      top: (displayH - _handleSize) / 2,
                      child: const _SliderHandle(),
                    ),

                    // ── Expand icon button (bottom-right) ──
                    if (widget.onExpandTap != null)
                      Positioned(
                        bottom: 12,
                        right: 12,
                        child: _ExpandButton(onTap: widget.onExpandTap!),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

/// Handle circle diameter.
const double _handleSize = 36;

/// Expand button diameter.
const double _expandSize = 36;

// ── Private widgets ─────────────────────────────────────────────────────────

/// Image layer loaded from a file path using [BoxFit.contain].
///
/// The image is centered within the available area; any remaining space
/// shows the parent's [AppColors.surfaceContainer] background.
class _ImageLayer extends StatelessWidget {
  const _ImageLayer({required this.imagePath});

  final String imagePath;

  @override
  Widget build(BuildContext context) {
    return Image.file(
      File(imagePath),
      fit: BoxFit.contain,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, _, _) => const ColoredBox(
        color: AppColors.surfaceContainer,
        child: SizedBox.expand(),
      ),
    );
  }
}

/// Clips the child to the left portion of the available area up to [right].
///
/// This creates the "after on the left" effect: the after image is only
/// visible from x=0 to x=[right].
class _LeftClipClipper extends CustomClipper<Rect> {
  _LeftClipClipper(this.right);

  final double right;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(0, 0, right, size.height);

  @override
  bool shouldReclip(_LeftClipClipper oldClipper) => oldClipper.right != right;
}

/// 36px white circle drag handle with left/right chevron arrows.
class _SliderHandle extends StatelessWidget {
  const _SliderHandle();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _handleSize,
      height: _handleSize,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        boxShadow: AppShadows.handle,
      ),
      child: CustomPaint(painter: _ChevronPainter()),
    );
  }
}

/// Draws left and right chevron arrows inside the drag handle.
///
/// Matches the Figma SVG:
///   left:  M7 6 L4 10 L7 14
///   right: M13 6 L16 10 L13 14
/// Scaled to the 36px handle (the SVG viewBox is 20x20, so we scale
/// coordinates relative to the handle size).
class _ChevronPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.background
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    // Scale factor: SVG viewBox 20x20 -> handle size
    final sx = size.width / 20;
    final sy = size.height / 20;

    // Left chevron: M7,6 L4,10 L7,14
    final leftPath = Path()
      ..moveTo(7 * sx, 6 * sy)
      ..lineTo(4 * sx, 10 * sy)
      ..lineTo(7 * sx, 14 * sy);
    canvas.drawPath(leftPath, paint);

    // Right chevron: M13,6 L16,10 L13,14
    final rightPath = Path()
      ..moveTo(13 * sx, 6 * sy)
      ..lineTo(16 * sx, 10 * sy)
      ..lineTo(13 * sx, 14 * sy);
    canvas.drawPath(rightPath, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 36px expand icon button with semi-transparent background and blur backdrop.
class _ExpandButton extends StatelessWidget {
  const _ExpandButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Container(
            width: _expandSize,
            height: _expandSize,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0x80000000), // rgba(0,0,0,0.5)
            ),
            child: CustomPaint(painter: _ExpandIconPainter()),
          ),
        ),
      ),
    );
  }
}

/// Draws the expand/fullscreen icon matching the Figma SVG.
///
/// SVG paths (viewBox 16x16):
///   M10,2 h4 v4      (top-right corner)
///   M6,14 H2 v-4     (bottom-left corner)
///   M14,2 L9.5,6.5   (top-right diagonal)
///   M2,14 L6.5,9.5   (bottom-left diagonal)
class _ExpandIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    // Center the 16x16 icon in the 36x36 circle
    final offsetX = (size.width - 16) / 2;
    final offsetY = (size.height - 16) / 2;

    Offset p(double x, double y) => Offset(x + offsetX, y + offsetY);

    // Top-right corner: M10,2 h4 v4
    final topRight = Path()
      ..moveTo(p(10, 2).dx, p(10, 2).dy)
      ..lineTo(p(14, 2).dx, p(14, 2).dy)
      ..lineTo(p(14, 6).dx, p(14, 6).dy);
    canvas.drawPath(topRight, paint);

    // Bottom-left corner: M6,14 H2 v-4
    final bottomLeft = Path()
      ..moveTo(p(6, 14).dx, p(6, 14).dy)
      ..lineTo(p(2, 14).dx, p(2, 14).dy)
      ..lineTo(p(2, 10).dx, p(2, 10).dy);
    canvas.drawPath(bottomLeft, paint);

    // Top-right diagonal: M14,2 L9.5,6.5
    canvas.drawLine(p(14, 2), p(9.5, 6.5), paint);

    // Bottom-left diagonal: M2,14 L6.5,9.5
    canvas.drawLine(p(2, 14), p(6.5, 9.5), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
