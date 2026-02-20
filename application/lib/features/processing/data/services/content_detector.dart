import 'package:application/features/face_flow/domain/usecases/detect_faces_usecase.dart';
import 'package:application/features/document_flow/domain/usecases/recognize_text_usecase.dart';
import 'package:application/features/history/domain/enums/processing_type.dart';

/// Service that determines the content type of an image by running
/// ML Kit face detection and text recognition.
///
/// Detection priority: faces take precedence over text. If faces are found,
/// [ProcessingType.face] is returned immediately without running text
/// recognition. If no faces are found but text is detected,
/// [ProcessingType.document] is returned. If neither is found, the method
/// defaults to [ProcessingType.document].
///
/// Reuses the shared [DetectFacesUseCase] and [RecognizeTextUseCase]
/// instances to avoid creating duplicate ML Kit detectors (multiple
/// active instances can cause silent failures on iOS).
class ContentDetector {
  /// Creates a [ContentDetector].
  ///
  /// Accepts the shared use case instances that are also used by the
  /// face and document processing pipelines.
  ContentDetector({
    required DetectFacesUseCase detectFacesUseCase,
    required RecognizeTextUseCase recognizeTextUseCase,
  }) : _detectFaces = detectFacesUseCase,
       _recognizeText = recognizeTextUseCase;

  final DetectFacesUseCase _detectFaces;
  final RecognizeTextUseCase _recognizeText;

  /// Analyses the image at [imagePath] and returns the detected content type.
  ///
  /// Runs face detection first (priority). If faces are found, returns
  /// [ProcessingType.face] immediately. Otherwise runs text recognition
  /// and returns [ProcessingType.document] if text is found.
  ///
  /// Detections are run sequentially (not concurrently) because ML Kit on
  /// iOS can produce unreliable results when two detectors process the same
  /// image at the same time.
  ///
  /// Throws if the image file does not exist.
  Future<ProcessingType> detect(String imagePath) async {
    // Run face detection first -- faces take priority.
    final faces = await _detectFaces(imagePath);

    if (faces.isNotEmpty) {
      return ProcessingType.face;
    }

    // No faces found -- try text recognition.
    final recognizedText = await _recognizeText(imagePath);

    if (recognizedText.text.trim().isNotEmpty) {
      return ProcessingType.document;
    }

    // Default to document pipeline when nothing specific is detected.
    return ProcessingType.document;
  }
}
