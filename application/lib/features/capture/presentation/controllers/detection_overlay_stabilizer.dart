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
    this.maxMatchAreaRatio = double.infinity,
    this.singleRectMode = false,
    this.maxMoveFactor = double.infinity,
    this.maxGrowFactor = double.infinity,
    this.maxShrinkFactor = 1.0,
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
      maxMatchAreaRatio: 2.2,
      singleRectMode: true,
      maxMoveFactor: 0.12,
      maxGrowFactor: 0.12,
      maxShrinkFactor: 0.10,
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

  /// Maximum allowed area ratio between track and candidate detection.
  ///
  /// Helps reject abrupt oversized outliers from being matched to an existing
  /// track. `double.infinity` disables this guard.
  final double maxMatchAreaRatio;

  /// Whether to maintain exactly one tracked rectangle.
  ///
  /// Used for document mode where one stable boundary box is expected.
  final bool singleRectMode;

  /// Maximum center movement per frame as a fraction of current rect size.
  final double maxMoveFactor;

  /// Maximum width/height growth per frame as a fraction of current size.
  final double maxGrowFactor;

  /// Maximum width/height shrink per frame as a fraction of current size.
  final double maxShrinkFactor;

  final List<_TrackedRect> _tracks = <_TrackedRect>[];
  _TrackedRect? _singleTrack;

  /// Updates the stabilizer with raw detections and returns stable rectangles.
  List<Rect> update(List<Rect> detections) {
    final orderedDetections = _sortRects(detections);
    if (singleRectMode) {
      return _updateSingleRect(orderedDetections);
    }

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
    _singleTrack = null;
  }

  List<Rect> _updateSingleRect(List<Rect> detections) {
    final track = _singleTrack;
    if (detections.isEmpty) {
      if (track == null) {
        return const <Rect>[];
      }
      track.missedFrames++;
      if (track.missedFrames > maxMissedFrames) {
        _singleTrack = null;
        return const <Rect>[];
      }
      return track.hits >= minDetectionsForConfirmation
          ? <Rect>[track.rect]
          : const <Rect>[];
    }

    if (track == null) {
      _singleTrack = _TrackedRect(
        rect: _pickPrimaryDetection(detections),
        hits: 1,
        missedFrames: 0,
      );
      return _singleTrack!.hits >= minDetectionsForConfirmation
          ? <Rect>[_singleTrack!.rect]
          : const <Rect>[];
    }

    final used = List<bool>.filled(detections.length, false);
    final matchIndex = _findBestDetection(
      track: track,
      detections: detections,
      usedDetection: used,
    );

    if (matchIndex == null) {
      track.missedFrames++;
      if (track.missedFrames > maxMissedFrames) {
        _singleTrack = _TrackedRect(
          rect: _pickPrimaryDetection(detections),
          hits: 1,
          missedFrames: 0,
        );
      }
    } else {
      final matchedRect = detections[matchIndex];
      final boundedRect = _constrainPerFrameDelta(track.rect, matchedRect);
      track.rect = _smoothRect(track.rect, boundedRect);
      track.hits++;
      track.missedFrames = 0;
    }

    final visibleTrack = _singleTrack;
    if (visibleTrack == null ||
        visibleTrack.hits < minDetectionsForConfirmation) {
      return const <Rect>[];
    }
    return <Rect>[visibleTrack.rect];
  }

  Rect _pickPrimaryDetection(List<Rect> detections) {
    final sorted = detections.toList(growable: false)
      ..sort((a, b) {
        final areaA = a.width * a.height;
        final areaB = b.width * b.height;
        final areaCompare = areaB.compareTo(areaA);
        if (areaCompare != 0) {
          return areaCompare;
        }
        final topCompare = a.top.compareTo(b.top);
        if (topCompare != 0) {
          return topCompare;
        }
        return a.left.compareTo(b.left);
      });
    return sorted.first;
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
      if (!_isAreaCompatible(track.rect, detections[i])) continue;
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
      if (!_isAreaCompatible(track.rect, detections[i])) continue;
      final distance = _centerDistance(track.rect, detections[i]);
      if (distance <= maxDistance && distance < closestDistance) {
        closestDistance = distance;
        closestIndex = i;
      }
    }

    return closestIndex;
  }

  bool _isAreaCompatible(Rect a, Rect b) {
    if (maxMatchAreaRatio.isInfinite) {
      return true;
    }
    final areaA = a.width * a.height;
    final areaB = b.width * b.height;
    if (areaA <= 0 || areaB <= 0) {
      return false;
    }
    final ratio = math.max(areaA, areaB) / math.min(areaA, areaB);
    return ratio <= maxMatchAreaRatio;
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

  Rect _constrainPerFrameDelta(Rect previous, Rect next) {
    final hasMoveCap = !maxMoveFactor.isInfinite;
    final hasGrowCap = !maxGrowFactor.isInfinite;
    final hasShrinkCap = maxShrinkFactor < 1.0;
    if (!hasMoveCap && !hasGrowCap && !hasShrinkCap) {
      return next;
    }

    final prevWidth = math.max(1.0, previous.width);
    final prevHeight = math.max(1.0, previous.height);
    final prevCenterX = previous.left + (prevWidth / 2.0);
    final prevCenterY = previous.top + (prevHeight / 2.0);

    final nextCenterX = next.left + (next.width / 2.0);
    final nextCenterY = next.top + (next.height / 2.0);
    final maxDx = hasMoveCap ? prevWidth * maxMoveFactor : double.infinity;
    final maxDy = hasMoveCap ? prevHeight * maxMoveFactor : double.infinity;

    final clampedCenterX =
        prevCenterX + (nextCenterX - prevCenterX).clamp(-maxDx, maxDx);
    final clampedCenterY =
        prevCenterY + (nextCenterY - prevCenterY).clamp(-maxDy, maxDy);

    final minScale = hasShrinkCap
        ? math.max(0.05, 1.0 - maxShrinkFactor.clamp(0.0, 0.95))
        : 0.0;
    final maxScale = hasGrowCap ? 1.0 + maxGrowFactor : double.infinity;

    final clampedWidth = next.width
        .clamp(prevWidth * minScale, prevWidth * maxScale)
        .toDouble();
    final clampedHeight = next.height
        .clamp(prevHeight * minScale, prevHeight * maxScale)
        .toDouble();

    return Rect.fromCenter(
      center: Offset(clampedCenterX.toDouble(), clampedCenterY.toDouble()),
      width: clampedWidth,
      height: clampedHeight,
    );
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
