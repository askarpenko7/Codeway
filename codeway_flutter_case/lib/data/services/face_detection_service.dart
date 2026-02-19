import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class FaceDetectionService {
  FaceDetectionService({FaceDetector? faceDetector})
      : _faceDetector = faceDetector ??
            FaceDetector(
              options: FaceDetectorOptions(
                enableContours: false,
                enableLandmarks: false,
              ),
            );

  final FaceDetector _faceDetector;

  Future<List<Face>> detectFromPath(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    return _faceDetector.processImage(inputImage);
  }

  Future<void> close() async {
    await _faceDetector.close();
  }
}

