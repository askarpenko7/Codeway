import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Active detector mode for a frame.
enum RealtimeDetectionMode { none, face, text }

/// Result payload for a realtime overlay frame.
class RealtimeDetectionResult {
  const RealtimeDetectionResult({required this.mode, required this.rects});

  const RealtimeDetectionResult.none()
    : mode = RealtimeDetectionMode.none,
      rects = const <Rect>[];

  final RealtimeDetectionMode mode;
  final List<Rect> rects;
}

/// Service that runs ML Kit face detection **and** text recognition on live
/// camera frames.
///
/// Uses [FaceDetectorMode.fast] (optimised for real-time) and face tracking
/// for stable bounding-box IDs across frames. When no faces are found, falls
/// back to text recognition and returns text block bounding boxes instead.
///
/// Detection is throttled by skipping frames while a previous detection is
/// still in progress, which naturally adapts to device speed.
///
/// Platform differences:
/// - **Android**: Camera frames arrive in NV21 (YUV 420 888) format.
/// - **iOS**: Camera frames arrive in BGRA8888 format.
///
/// Call [dispose] when the service is no longer needed to release the
/// underlying ML Kit resources.
class RealtimeDetectionService {
  RealtimeDetectionService()
    : _faceDetector = FaceDetector(
        options: FaceDetectorOptions(
          enableLandmarks: false,
          enableContours: false,
          enableClassification: false,
          enableTracking: true,
          performanceMode: FaceDetectorMode.fast,
        ),
      ),
      _textRecognizer = TextRecognizer();

  final FaceDetector _faceDetector;
  final TextRecognizer _textRecognizer;

  /// Guards against overlapping detection calls. When `true`, incoming
  /// frames are silently dropped until the current detection finishes.
  bool _isProcessing = false;

  /// Whether [dispose] has been called.
  bool _isDisposed = false;

  /// Processes a single [CameraImage] frame and returns a mode-aware detection
  /// payload in the camera sensor's coordinate space.
  ///
  /// Tries face detection first. If no faces are found, falls back to text
  /// recognition and returns text block bounding boxes.
  ///
  /// Returns [RealtimeDetectionResult.none] when neither faces nor text
  /// are found.
  ///
  /// Returns `null` when:
  /// - A previous detection is still in progress (throttle).
  /// - The service has been disposed.
  ///
  /// [sensorOrientation] is the camera sensor orientation in degrees
  /// (typically 90 or 270 on mobile devices).
  Future<RealtimeDetectionResult?> detect(
    CameraImage image,
    int sensorOrientation,
  ) async {
    if (_isProcessing || _isDisposed) return null;

    _isProcessing = true;
    try {
      final inputImage = _buildInputImage(image, sensorOrientation);
      if (inputImage == null) return null;

      // Try face detection first.
      final faces = await _faceDetector.processImage(inputImage);
      if (faces.isNotEmpty) {
        return RealtimeDetectionResult(
          mode: RealtimeDetectionMode.face,
          rects: _sortRects(faces.map((face) => face.boundingBox)),
        );
      }

      // No faces — fall back to text recognition.
      final recognized = await _textRecognizer.processImage(inputImage);
      if (recognized.blocks.isNotEmpty) {
        final mergedBlocks = _aggregateTextRects(
          recognized.blocks.map((block) => block.boundingBox).toList(),
        );
        if (mergedBlocks.isNotEmpty) {
          return RealtimeDetectionResult(
            mode: RealtimeDetectionMode.text,
            rects: mergedBlocks,
          );
        }
      }

      return const RealtimeDetectionResult.none();
    } catch (_) {
      // Silently ignore detection errors on individual frames --
      // transient issues (e.g. bad frame data) should not crash the app.
      return const RealtimeDetectionResult.none();
    } finally {
      _isProcessing = false;
    }
  }

  List<Rect> _aggregateTextRects(List<Rect> rawRects) {
    final validRects = rawRects.where(_isValidRect).toList(growable: false);
    if (validRects.isEmpty) {
      return const <Rect>[];
    }

    final areaFiltered = _filterAreaOutliers(validRects);
    final candidates = areaFiltered.isEmpty ? validRects : areaFiltered;

    final inliers = _selectDocumentInliers(candidates);
    final estimationRects = inliers.length >= 2 ? inliers : candidates;

    final lefts =
        estimationRects.map((rect) => rect.left).toList(growable: false)
          ..sort();
    final tops = estimationRects.map((rect) => rect.top).toList(growable: false)
      ..sort();
    final rights =
        estimationRects.map((rect) => rect.right).toList(growable: false)
          ..sort();
    final bottoms =
        estimationRects.map((rect) => rect.bottom).toList(growable: false)
          ..sort();

    var estimatedBounds = Rect.fromLTRB(
      _percentile(lefts, 0.10),
      _percentile(tops, 0.10),
      _percentile(rights, 0.90),
      _percentile(bottoms, 0.90),
    );

    if (!_isValidRect(estimatedBounds)) {
      return const <Rect>[];
    }

    estimatedBounds = _applyConservativeDocumentPadding(
      estimatedBounds,
      estimationRects,
    );
    return <Rect>[estimatedBounds];
  }

  bool _isValidRect(Rect rect) {
    if (rect.width < 8 || rect.height < 8) {
      return false;
    }
    final area = rect.width * rect.height;
    if (area < 120) {
      return false;
    }
    final shortSide = math.max(1.0, math.min(rect.width, rect.height));
    final longSide = math.max(rect.width, rect.height);
    final aspectRatio = longSide / shortSide;
    return aspectRatio <= 16.0;
  }

  List<Rect> _selectDocumentInliers(List<Rect> rects) {
    if (rects.length <= 2) {
      return rects;
    }

    final centersX =
        rects
            .map((rect) => rect.left + (rect.width / 2.0))
            .toList(growable: false)
          ..sort();
    final centersY =
        rects
            .map((rect) => rect.top + (rect.height / 2.0))
            .toList(growable: false)
          ..sort();
    final widths = rects.map((rect) => rect.width).toList(growable: false)
      ..sort();
    final heights = rects.map((rect) => rect.height).toList(growable: false)
      ..sort();
    final areas =
        rects.map((rect) => rect.width * rect.height).toList(growable: false)
          ..sort();

    final medianCenterX = _median(centersX);
    final medianCenterY = _median(centersY);
    final medianWidth = _median(widths);
    final medianHeight = _median(heights);
    final madCenterX = _medianAbsoluteDeviation(centersX, medianCenterX);
    final madCenterY = _medianAbsoluteDeviation(centersY, medianCenterY);
    final madWidth = _medianAbsoluteDeviation(widths, medianWidth);
    final madHeight = _medianAbsoluteDeviation(heights, medianHeight);

    final q1Area = _percentile(areas, 0.25);
    final q3Area = _percentile(areas, 0.75);
    final iqrArea = math.max(1.0, q3Area - q1Area);
    final minArea = math.max(80.0, q1Area - (1.5 * iqrArea));
    final maxArea = math.max(minArea * 1.5, q3Area + (2.0 * iqrArea));

    final inliers = rects
        .where(
          (rect) => _isRectInlier(
            rect: rect,
            medianCenterX: medianCenterX,
            medianCenterY: medianCenterY,
            medianWidth: medianWidth,
            medianHeight: medianHeight,
            madCenterX: madCenterX,
            madCenterY: madCenterY,
            madWidth: madWidth,
            madHeight: madHeight,
            minArea: minArea,
            maxArea: maxArea,
          ),
        )
        .toList(growable: false);

    if (inliers.length >= 2) {
      return inliers;
    }
    return rects;
  }

  bool _isRectInlier({
    required Rect rect,
    required double medianCenterX,
    required double medianCenterY,
    required double medianWidth,
    required double medianHeight,
    required double madCenterX,
    required double madCenterY,
    required double madWidth,
    required double madHeight,
    required double minArea,
    required double maxArea,
  }) {
    final centerX = rect.left + (rect.width / 2.0);
    final centerY = rect.top + (rect.height / 2.0);
    final area = rect.width * rect.height;

    final centerXTolerance = math.max(24.0, madCenterX * 3.5);
    final centerYTolerance = math.max(24.0, madCenterY * 3.5);
    final widthTolerance = math.max(16.0, madWidth * 3.2);
    final heightTolerance = math.max(16.0, madHeight * 3.2);

    final centerXInRange = (centerX - medianCenterX).abs() <= centerXTolerance;
    final centerYInRange = (centerY - medianCenterY).abs() <= centerYTolerance;
    final widthInRange = (rect.width - medianWidth).abs() <= widthTolerance;
    final heightInRange = (rect.height - medianHeight).abs() <= heightTolerance;
    final areaInRange = area >= minArea && area <= maxArea;

    return centerXInRange &&
        centerYInRange &&
        widthInRange &&
        heightInRange &&
        areaInRange;
  }

  List<Rect> _filterAreaOutliers(List<Rect> rects) {
    if (rects.length <= 1) {
      return rects;
    }

    if (rects.length == 2) {
      final areaA = rects[0].width * rects[0].height;
      final areaB = rects[1].width * rects[1].height;
      final ratio =
          math.max(areaA, areaB) / math.max(1.0, math.min(areaA, areaB));
      if (ratio > 8.0) {
        return <Rect>[areaA <= areaB ? rects[0] : rects[1]];
      }
      return rects;
    }

    final areas =
        rects.map((rect) => rect.width * rect.height).toList(growable: false)
          ..sort();
    final q1 = _percentile(areas, 0.25);
    final q3 = _percentile(areas, 0.75);
    final iqr = math.max(1.0, q3 - q1);
    final minArea = math.max(90.0, q1 - (1.5 * iqr));
    final maxArea = math.max(minArea * 1.5, q3 + (2.0 * iqr));

    return rects
        .where((rect) {
          final area = rect.width * rect.height;
          return area >= minArea && area <= maxArea;
        })
        .toList(growable: false);
  }

  Rect _applyConservativeDocumentPadding(Rect bounds, List<Rect> sourceRects) {
    final widths = sourceRects.map((rect) => rect.width).toList(growable: false)
      ..sort();
    final heights =
        sourceRects.map((rect) => rect.height).toList(growable: false)..sort();
    final medianWidth = _median(widths);
    final medianHeight = _median(heights);

    final horizontalPad = (bounds.width * 0.05)
        .clamp(6.0, math.max(18.0, medianWidth))
        .toDouble();
    final topPad = (bounds.height * 0.08)
        .clamp(8.0, math.max(24.0, medianHeight * 2.0))
        .toDouble();
    final bottomPad = (bounds.height * 0.12)
        .clamp(10.0, math.max(32.0, medianHeight * 2.8))
        .toDouble();

    return Rect.fromLTRB(
      math.max(0.0, bounds.left - horizontalPad),
      math.max(0.0, bounds.top - topPad),
      bounds.right + horizontalPad,
      bounds.bottom + bottomPad,
    );
  }

  double _medianAbsoluteDeviation(
    List<double> sortedValues,
    double medianValue,
  ) {
    if (sortedValues.isEmpty) {
      return 0.0;
    }
    final deviations =
        sortedValues
            .map((value) => (value - medianValue).abs())
            .toList(growable: false)
          ..sort();
    return _median(deviations);
  }

  double _percentile(List<double> sortedValues, double percentile) {
    if (sortedValues.isEmpty) {
      return 0;
    }
    if (sortedValues.length == 1) {
      return sortedValues.first;
    }

    final clampedPercentile = percentile.clamp(0.0, 1.0).toDouble();
    final rank = clampedPercentile * (sortedValues.length - 1);
    final lowerIndex = rank.floor();
    final upperIndex = rank.ceil();
    if (lowerIndex == upperIndex) {
      return sortedValues[lowerIndex];
    }
    final weight = rank - lowerIndex;
    return sortedValues[lowerIndex] * (1 - weight) +
        sortedValues[upperIndex] * weight;
  }

  double _median(List<double> sortedValues) {
    if (sortedValues.isEmpty) {
      return 0;
    }
    final middle = sortedValues.length ~/ 2;
    if (sortedValues.length.isOdd) {
      return sortedValues[middle];
    }
    return (sortedValues[middle - 1] + sortedValues[middle]) / 2.0;
  }

  List<Rect> _sortRects(Iterable<Rect> rects) {
    final sorted = rects.toList(growable: true);
    sorted.sort((a, b) {
      final topDelta = (a.top - b.top).abs();
      if (topDelta > 4.0) {
        return a.top.compareTo(b.top);
      }
      return a.left.compareTo(b.left);
    });
    return sorted;
  }

  /// Builds an [InputImage] from a [CameraImage] frame.
  ///
  /// Returns `null` if the image format is unsupported or the frame data
  /// is incomplete.
  InputImage? _buildInputImage(CameraImage image, int sensorOrientation) {
    final InputImageFormat format;

    if (Platform.isAndroid) {
      format = InputImageFormat.nv21;
    } else if (Platform.isIOS) {
      format = InputImageFormat.bgra8888;
    } else {
      return null;
    }

    final rotation = _rotationFromDegrees(sensorOrientation);
    if (rotation == null) return null;

    // For NV21 (Android) and BGRA (iOS), the first plane contains the
    // data we need.
    final plane = image.planes.first;

    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  /// Maps a sensor orientation in degrees to an [InputImageRotation] enum.
  InputImageRotation? _rotationFromDegrees(int degrees) {
    return switch (degrees) {
      0 => InputImageRotation.rotation0deg,
      90 => InputImageRotation.rotation90deg,
      180 => InputImageRotation.rotation180deg,
      270 => InputImageRotation.rotation270deg,
      _ => null,
    };
  }

  /// Releases the underlying ML Kit resources.
  ///
  /// After calling this, [detect] will return empty results.
  Future<void> dispose() async {
    _isDisposed = true;
    await _faceDetector.close();
    await _textRecognizer.close();
  }
}
