import 'dart:io';
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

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

  /// Processes a single [CameraImage] frame and returns detected bounding
  /// boxes in the camera sensor's coordinate space.
  ///
  /// Tries face detection first. If no faces are found, falls back to text
  /// recognition and returns text block bounding boxes.
  ///
  /// Returns an empty list when:
  /// - A previous detection is still in progress (throttle).
  /// - The service has been disposed.
  /// - Neither faces nor text are found.
  ///
  /// [sensorOrientation] is the camera sensor orientation in degrees
  /// (typically 90 or 270 on mobile devices).
  Future<List<Rect>> detect(
    CameraImage image,
    int sensorOrientation,
  ) async {
    if (_isProcessing || _isDisposed) return const [];

    _isProcessing = true;
    try {
      final inputImage = _buildInputImage(image, sensorOrientation);
      if (inputImage == null) return const [];

      // Try face detection first.
      final faces = await _faceDetector.processImage(inputImage);
      if (faces.isNotEmpty) {
        return faces.map((f) => f.boundingBox).toList();
      }

      // No faces — fall back to text recognition.
      final recognized = await _textRecognizer.processImage(inputImage);
      if (recognized.blocks.isNotEmpty) {
        return recognized.blocks.map((b) => b.boundingBox).toList();
      }

      return const [];
    } catch (_) {
      // Silently ignore detection errors on individual frames --
      // transient issues (e.g. bad frame data) should not crash the app.
      return const [];
    } finally {
      _isProcessing = false;
    }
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
