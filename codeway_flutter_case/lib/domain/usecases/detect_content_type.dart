import '../../data/services/face_detection_service.dart';
import '../../data/services/text_recognition_service.dart';
import '../enums/processing_type.dart';

class DetectContentType {
  DetectContentType({
    required this.faceDetectionService,
    required this.textRecognitionService,
  });

  final FaceDetectionService faceDetectionService;
  final TextRecognitionService textRecognitionService;

  Future<ProcessingType> call(String imagePath) async {
    final faces = await faceDetectionService.detectFromPath(imagePath);
    if (faces.isNotEmpty) return ProcessingType.face;

    final recognizedText = await textRecognitionService.detectFromPath(imagePath);
    if (recognizedText.text.trim().isNotEmpty) return ProcessingType.document;

    throw NoContentDetectedException();
  }
}

class NoContentDetectedException implements Exception {
  @override
  String toString() => 'NoContentDetectedException';
}

