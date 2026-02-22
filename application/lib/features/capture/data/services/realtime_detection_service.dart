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
    final validRects = rawRects.where(_isValidRect).toList();
    if (validRects.isEmpty) {
      return const <Rect>[];
    }

    final merged = <Rect>[];
    for (final rect in _sortRects(validRects)) {
      var mergedIndex = -1;
      for (var i = 0; i < merged.length; i++) {
        if (_shouldMergeTextRects(merged[i], rect)) {
          mergedIndex = i;
          break;
        }
      }

      if (mergedIndex >= 0) {
        merged[mergedIndex] = _enclose(merged[mergedIndex], rect);
      } else {
        merged.add(rect);
      }
    }

    final paddedRects = _sortRects(merged.map(_padTextRect));
    if (paddedRects.length <= 1) {
      return paddedRects;
    }

    final enclosing = _encloseAll(paddedRects);
    final enclosingArea = enclosing.width * enclosing.height;
    final totalArea = paddedRects.fold<double>(
      0,
      (sum, rect) => sum + (rect.width * rect.height),
    );

    final shouldUseSingleRect =
        paddedRects.length >= 3 ||
        (enclosingArea > 0 && (totalArea / enclosingArea) > 0.42);

    return shouldUseSingleRect ? <Rect>[enclosing] : paddedRects;
  }

  bool _isValidRect(Rect rect) => rect.width >= 8 && rect.height >= 8;

  bool _shouldMergeTextRects(Rect a, Rect b) {
    if (a.overlaps(b)) {
      return true;
    }

    final minSide = math.min(
      math.min(a.width, a.height),
      math.min(b.width, b.height),
    );
    final proximity = math.max(10.0, minSide * 0.35);
    return a.inflate(proximity).overlaps(b);
  }

  Rect _padTextRect(Rect rect) {
    final pad = math.max(6.0, math.min(rect.width, rect.height) * 0.08);
    return Rect.fromLTRB(
      rect.left - pad,
      rect.top - pad,
      rect.right + pad,
      rect.bottom + pad,
    );
  }

  Rect _enclose(Rect a, Rect b) {
    return Rect.fromLTRB(
      math.min(a.left, b.left),
      math.min(a.top, b.top),
      math.max(a.right, b.right),
      math.max(a.bottom, b.bottom),
    );
  }

  Rect _encloseAll(List<Rect> rects) {
    var left = rects.first.left;
    var top = rects.first.top;
    var right = rects.first.right;
    var bottom = rects.first.bottom;

    for (var i = 1; i < rects.length; i++) {
      final rect = rects[i];
      left = math.min(left, rect.left);
      top = math.min(top, rect.top);
      right = math.max(right, rect.right);
      bottom = math.max(bottom, rect.bottom);
    }

    return Rect.fromLTRB(left, top, right, bottom);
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
