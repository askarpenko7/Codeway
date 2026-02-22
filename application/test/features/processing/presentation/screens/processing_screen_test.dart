import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:mocktail/mocktail.dart';

import 'package:application/features/document_flow/data/services/document_processing_service.dart';
import 'package:application/features/face_flow/data/services/face_processing_service.dart';
import 'package:application/features/processing/data/services/content_detector.dart';
import 'package:application/features/processing/presentation/controllers/processing_controller.dart';
import 'package:application/features/processing/presentation/screens/processing_screen.dart';

// ---------------------------------------------------------------------------
// Mocks
// ---------------------------------------------------------------------------

class _MockContentDetector extends Mock implements ContentDetector {}

class _MockFaceProcessingService extends Mock
    implements FaceProcessingService {}

class _MockDocumentProcessingService extends Mock
    implements DocumentProcessingService {}

// ---------------------------------------------------------------------------
// Test helper
// ---------------------------------------------------------------------------

/// Builds a minimal GetMaterialApp hosting the ProcessingScreen.
///
/// A [ProcessingController] is created with mocked dependencies. Since
/// [Get.arguments] is `null`, `onInit` sets `imagePath = ''` and immediately
/// enters the generic error state. The caller can then override [errorType]
/// before the next frame to trigger the desired error state variant.
Widget _buildTestApp({required String errorType}) {
  Get.reset();
  Get.testMode = true;

  final controller = ProcessingController(
    contentDetector: _MockContentDetector(),
    faceProcessingService: _MockFaceProcessingService(),
    documentProcessingService: _MockDocumentProcessingService(),
  );

  // Register the controller. Get.put triggers onInit, which sets
  // imagePath = '' and calls _setError(type: 'generic', ...) because the
  // path is empty. This is fine -- we override errorType below.
  Get.put<ProcessingController>(controller);

  // Override the error type to the desired variant.
  controller.errorType.value = errorType;

  return GetMaterialApp(
    home: const ProcessingScreen(),
    theme: ThemeData.dark(useMaterial3: true),
  );
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  tearDown(() {
    Get.reset();
  });

  group('ProcessingScreen error states', () {
    testWidgets(
      'generic error state shows "Processing Failed" and action buttons',
      (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp(errorType: 'generic'));
        await tester.pumpAndSettle();

        // Verify generic error state title.
        expect(find.text('Processing Failed'), findsOneWidget);

        // Verify action buttons.
        expect(find.text('Retry'), findsOneWidget);
        expect(find.text('Pick Another Image'), findsOneWidget);
        expect(find.text('Go Home'), findsOneWidget);
      },
    );

    testWidgets(
      'no faces error state shows "No Faces Detected" and fallback buttons',
      (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp(errorType: 'no_faces'));
        await tester.pumpAndSettle();

        // Verify no-faces error state title.
        expect(find.text('No Faces Detected'), findsOneWidget);

        // Verify specific action buttons.
        expect(find.text('Try Another Photo'), findsOneWidget);
        expect(find.text('Scan as Document'), findsOneWidget);
        expect(find.text('Go Home'), findsOneWidget);
      },
    );

    testWidgets(
      'no text error state shows "No Text Found" and fallback buttons',
      (WidgetTester tester) async {
        await tester.pumpWidget(_buildTestApp(errorType: 'no_text'));
        await tester.pumpAndSettle();

        // Verify no-text error state title.
        expect(find.text('No Text Found'), findsOneWidget);

        // Verify specific action buttons.
        expect(find.text('Try Another Photo'), findsOneWidget);
        expect(find.text('Process as Face'), findsOneWidget);
        expect(find.text('Go Home'), findsOneWidget);
      },
    );
  });
}
