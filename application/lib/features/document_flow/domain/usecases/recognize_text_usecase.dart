import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Use case that recognizes text in a document image.
///
/// Wraps ML Kit's [TextRecognizer] and returns a [RecognizedText] result
/// containing all detected text blocks with their bounding boxes and
/// content. The recognizer is created once and reused across calls;
/// call [dispose] when the use case is no longer needed.
class RecognizeTextUseCase {
  /// Creates a [RecognizeTextUseCase].
  ///
  /// Optionally accepts a pre-configured [TextRecognizer] instance for
  /// testing. If omitted, a default Latin-script recognizer is created.
  RecognizeTextUseCase({TextRecognizer? textRecognizer})
      : _textRecognizer = textRecognizer ?? TextRecognizer();

  final TextRecognizer _textRecognizer;

  /// Recognizes text in the image at [imagePath].
  ///
  /// Returns a [RecognizedText] object containing the full recognized
  /// text string and a list of [TextBlock] instances, each with its
  /// own bounding box, lines, and elements.
  ///
  /// The returned [RecognizedText.text] is empty and
  /// [RecognizedText.blocks] is an empty list when no text is found.
  ///
  /// Throws [ArgumentError] if the image file does not exist.
  Future<RecognizedText> call(String imagePath) async {
    final file = File(imagePath);
    if (!await file.exists()) {
      throw ArgumentError('Image file does not exist: $imagePath');
    }

    final inputImage = InputImage.fromFilePath(imagePath);
    return _textRecognizer.processImage(inputImage);
  }

  /// Releases the resources held by the underlying [TextRecognizer].
  ///
  /// Call this when the use case is no longer needed (e.g. when the
  /// owning controller is disposed).
  Future<void> dispose() async {
    await _textRecognizer.close();
  }
}
