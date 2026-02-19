import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class TextRecognitionService {
  TextRecognitionService({TextRecognizer? textRecognizer})
      : _textRecognizer = textRecognizer ??
            TextRecognizer(script: TextRecognitionScript.latin);

  final TextRecognizer _textRecognizer;

  Future<RecognizedText> detectFromPath(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    return _textRecognizer.processImage(inputImage);
  }

  Future<void> close() async {
    await _textRecognizer.close();
  }
}

