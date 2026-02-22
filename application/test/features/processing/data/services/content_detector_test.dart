import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:mocktail/mocktail.dart';

import 'package:application/features/face_flow/domain/models/detected_face.dart';
import 'package:application/features/face_flow/domain/usecases/detect_faces_usecase.dart';
import 'package:application/features/document_flow/domain/usecases/recognize_text_usecase.dart';
import 'package:application/features/history/domain/enums/processing_type.dart';
import 'package:application/features/processing/data/services/content_detector.dart';

// ---------------------------------------------------------------------------
// Mocks
// ---------------------------------------------------------------------------

class _MockDetectFacesUseCase extends Mock implements DetectFacesUseCase {}

class _MockRecognizeTextUseCase extends Mock implements RecognizeTextUseCase {}

class _MockRecognizedText extends Mock implements RecognizedText {}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  late _MockDetectFacesUseCase mockDetectFaces;
  late _MockRecognizeTextUseCase mockRecognizeText;
  late ContentDetector detector;

  const testPath = '/tmp/test_image.jpg';

  setUp(() {
    mockDetectFaces = _MockDetectFacesUseCase();
    mockRecognizeText = _MockRecognizeTextUseCase();
    detector = ContentDetector(
      detectFacesUseCase: mockDetectFaces,
      recognizeTextUseCase: mockRecognizeText,
    );
  });

  group('ContentDetector', () {
    test('returns face when faces are detected', () async {
      // Arrange: face detection returns one face.
      when(() => mockDetectFaces(testPath)).thenAnswer(
        (_) async => [
          const DetectedFace(boundingBox: Rect.fromLTWH(10, 20, 100, 100)),
        ],
      );

      // Act
      final result = await detector.detect(testPath);

      // Assert
      expect(result, equals(ProcessingType.face));
      // Text recognition should NOT have been called (faces have priority).
      verifyNever(() => mockRecognizeText(any()));
    });

    test('returns document when no faces but text is detected', () async {
      // Arrange: no faces, but text found.
      when(() => mockDetectFaces(testPath)).thenAnswer((_) async => []);

      final mockText = _MockRecognizedText();
      when(() => mockText.text).thenReturn('Hello World');
      when(() => mockRecognizeText(testPath)).thenAnswer((_) async => mockText);

      // Act
      final result = await detector.detect(testPath);

      // Assert
      expect(result, equals(ProcessingType.document));
    });

    test(
      'returns face when both faces and text are present (priority)',
      () async {
        // Arrange: faces are detected -- text recognition should be skipped.
        when(() => mockDetectFaces(testPath)).thenAnswer(
          (_) async => [
            const DetectedFace(boundingBox: Rect.fromLTWH(10, 20, 100, 100)),
          ],
        );

        // Act
        final result = await detector.detect(testPath);

        // Assert: faces take priority even if text would also be found.
        expect(result, equals(ProcessingType.face));
        verifyNever(() => mockRecognizeText(any()));
      },
    );

    test('returns document when neither faces nor text are detected', () async {
      // Arrange: no faces, no text.
      when(() => mockDetectFaces(testPath)).thenAnswer((_) async => []);

      final mockText = _MockRecognizedText();
      when(() => mockText.text).thenReturn('');
      when(() => mockRecognizeText(testPath)).thenAnswer((_) async => mockText);

      // Act
      final result = await detector.detect(testPath);

      // Assert: defaults to document.
      expect(result, equals(ProcessingType.document));
    });
  });
}
