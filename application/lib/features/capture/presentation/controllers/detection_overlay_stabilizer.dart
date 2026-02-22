import 'dart:math' as math;
import 'dart:ui';

/// Stabilizes live detection rectangles across frames.
///
/// Applies a combination of:
/// - IoU-based temporal matching of detections to existing tracks
/// - Exponential moving average (EMA) smoothing for matched rectangles
/// - Short persistence window so overlays do not disappear on brief misses
///
/// This keeps document/text overlays visually stable while preserving
/// responsiveness for moving targets.
class DetectionOverlayStabilizer {
  DetectionOverlayStabilizer({
    this.smoothingFactor = 0.35,
    this.minIouForMatch = 0.20,
    this.maxMissedFrames = 4,
    this.minDetectionsForConfirmation = 1,
    this.updateEpsilonFactor = 0.015,
  });

  factory DetectionOverlayStabilizer.facePreset() {
    return DetectionOverlayStabilizer(
      smoothingFactor: 0.35,
      minIouForMatch: 0.20,
      maxMissedFrames: 4,
      minDetectionsForConfirmation: 1,
      updateEpsilonFactor: 0.015,
    );
  }

  factory DetectionOverlayStabilizer.textPreset() {
    return DetectionOverlayStabilizer(
      smoothingFactor: 0.20,
      minIouForMatch: 0.10,
      maxMissedFrames: 8,
      minDetectionsForConfirmation: 2,
      updateEpsilonFactor: 0.04,
    );
  }

  /// EMA blend factor used when smoothing matched rectangles.
  ///
  /// Closer to `1.0` follows raw detections more aggressively.
  final double smoothingFactor;

  /// Minimum IoU required to consider a detection a match for a track.
  final double minIouForMatch;

  /// Number of consecutive empty updates a track can survive.
  final int maxMissedFrames;

  /// Minimum matched detections before a track is emitted.
  final int minDetectionsForConfirmation;

  /// Fraction of box size used as jitter threshold during smoothing.
  final double updateEpsilonFactor;

  final List<_TrackedRect> _tracks = <_TrackedRect>[];

  /// Updates the stabilizer with raw detections and returns stable rectangles.
  List<Rect> update(List<Rect> detections) {
    final orderedDetections = _sortRects(detections);

    if (detections.isEmpty) {
      for (final track in _tracks) {
        track.missedFrames++;
      }
      _tracks.removeWhere((track) => track.missedFrames > maxMissedFrames);
      return _visibleRects();
    }

    final usedDetection = List<bool>.filled(orderedDetections.length, false);

    for (final track in _tracks) {
      final matchIndex = _findBestDetection(
        track: track,
        detections: orderedDetections,
        usedDetection: usedDetection,
      );

      if (matchIndex == null) {
        track.missedFrames++;
        continue;
      }

      usedDetection[matchIndex] = true;
      final matchedRect = orderedDetections[matchIndex];
      track.rect = _smoothRect(track.rect, matchedRect);
      track.hits++;
      track.missedFrames = 0;
    }

    for (var i = 0; i < orderedDetections.length; i++) {
      if (usedDetection[i]) continue;
      _tracks.add(
        _TrackedRect(rect: orderedDetections[i], hits: 1, missedFrames: 0),
      );
    }

    _tracks.removeWhere((track) => track.missedFrames > maxMissedFrames);
    return _visibleRects();
  }

  /// Clears all temporal state.
  void reset() {
    _tracks.clear();
  }

  int? _findBestDetection({
    required _TrackedRect track,
    required List<Rect> detections,
    required List<bool> usedDetection,
  }) {
    int? bestIouIndex;
    var bestIou = minIouForMatch;

    for (var i = 0; i < detections.length; i++) {
      if (usedDetection[i]) continue;
      final iou = _iou(track.rect, detections[i]);
      if (iou >= bestIou) {
        bestIou = iou;
        bestIouIndex = i;
      }
    }

    if (bestIouIndex != null) {
      return bestIouIndex;
    }

    // Fallback for quick movement where overlap temporarily drops:
    // match the closest center point within a size-relative threshold.
    int? closestIndex;
    var closestDistance = double.infinity;
    final maxDistance = math.max(track.rect.width, track.rect.height) * 0.75;

    for (var i = 0; i < detections.length; i++) {
      if (usedDetection[i]) continue;
      final distance = _centerDistance(track.rect, detections[i]);
      if (distance <= maxDistance && distance < closestDistance) {
        closestDistance = distance;
        closestIndex = i;
      }
    }

    return closestIndex;
  }

  List<Rect> _visibleRects() {
    final visible = <Rect>[];
    for (final track in _tracks) {
      if (track.hits >= minDetectionsForConfirmation) {
        visible.add(track.rect);
      }
    }
    return _sortRects(visible);
  }

  List<Rect> _sortRects(List<Rect> rects) {
    final sorted = rects.toList(growable: true);
    sorted.sort((a, b) {
      final topDelta = (a.top - b.top).abs();
      if (topDelta > 2.0) {
        return a.top.compareTo(b.top);
      }
      return a.left.compareTo(b.left);
    });
    return sorted;
  }

  Rect _smoothRect(Rect previous, Rect next) {
    final horizontalThreshold = math.max(
      2.0,
      previous.width * updateEpsilonFactor,
    );
    final verticalThreshold = math.max(
      2.0,
      previous.height * updateEpsilonFactor,
    );

    double blend(double oldValue, double newValue, double threshold) {
      final delta = newValue - oldValue;
      if (delta.abs() <= threshold) {
        return oldValue;
      }
      return oldValue + (delta * smoothingFactor);
    }

    final left = blend(previous.left, next.left, horizontalThreshold);
    final right = blend(previous.right, next.right, horizontalThreshold);
    final top = blend(previous.top, next.top, verticalThreshold);
    final bottom = blend(previous.bottom, next.bottom, verticalThreshold);

    if (right <= left || bottom <= top) {
      return next;
    }

    return Rect.fromLTRB(left, top, right, bottom);
  }

  double _centerDistance(Rect a, Rect b) {
    final ax = a.left + (a.width / 2);
    final ay = a.top + (a.height / 2);
    final bx = b.left + (b.width / 2);
    final by = b.top + (b.height / 2);
    final dx = ax - bx;
    final dy = ay - by;
    return math.sqrt((dx * dx) + (dy * dy));
  }

  double _iou(Rect a, Rect b) {
    final intersectionLeft = math.max(a.left, b.left);
    final intersectionTop = math.max(a.top, b.top);
    final intersectionRight = math.min(a.right, b.right);
    final intersectionBottom = math.min(a.bottom, b.bottom);

    final intersectionWidth = intersectionRight - intersectionLeft;
    final intersectionHeight = intersectionBottom - intersectionTop;
    if (intersectionWidth <= 0 || intersectionHeight <= 0) {
      return 0;
    }

    final intersectionArea = intersectionWidth * intersectionHeight;
    final unionArea =
        a.width * a.height + b.width * b.height - intersectionArea;
    if (unionArea <= 0) {
      return 0;
    }
    return intersectionArea / unionArea;
  }
}

class _TrackedRect {
  _TrackedRect({
    required this.rect,
    required this.hits,
    required this.missedFrames,
  });

  Rect rect;
  int hits;
  int missedFrames;
}
