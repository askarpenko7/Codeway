import 'package:get/get.dart';

import 'package:application/features/capture/presentation/bindings/camera_binding.dart';
import 'package:application/features/capture/presentation/screens/camera_screen.dart';
import 'package:application/features/face_flow/presentation/bindings/face_result_binding.dart';
import 'package:application/features/document_flow/presentation/bindings/document_result_binding.dart';
import 'package:application/features/document_flow/presentation/bindings/text_viewer_binding.dart';
import 'package:application/features/document_flow/presentation/screens/document_result_screen.dart';
import 'package:application/features/document_flow/presentation/screens/text_viewer_screen.dart';
import 'package:application/features/face_flow/presentation/bindings/preview_binding.dart';
import 'package:application/features/face_flow/presentation/screens/face_result_screen.dart';
import 'package:application/features/face_flow/presentation/screens/full_screen_preview.dart';
import 'package:application/features/history/presentation/bindings/history_detail_binding.dart';
import 'package:application/features/history/presentation/bindings/home_binding.dart';
import 'package:application/features/history/presentation/screens/history_detail_screen.dart';
import 'package:application/features/history/presentation/screens/home_screen.dart';
import 'package:application/features/processing/presentation/bindings/processing_binding.dart';
import 'package:application/features/processing/presentation/screens/processing_screen.dart';

/// Named route path constants and [GetPage] definitions for the application.
///
/// Route constants are grouped by feature flow. The capture modal is not a
/// page-level route -- it is displayed as a bottom sheet from the home screen.
abstract class AppRoutes {
  // ── Core ─────────────────────────────────────────────────────────────────
  /// Home screen showing processing history list.
  static const home = '/';

  // ── Capture ──────────────────────────────────────────────────────────────
  /// Camera capture screen with viewfinder and controls.
  static const camera = '/camera';

  // ── Processing ───────────────────────────────────────────────────────────
  /// Auto-detection and processing progress screen.
  static const processing = '/processing';

  // ── Results ──────────────────────────────────────────────────────────────
  /// Face processing result with before/after slider.
  static const faceResult = '/face-result';

  /// Document processing result with PDF badge and metadata.
  static const documentResult = '/document-result';

  // ── History ──────────────────────────────────────────────────────────────
  /// History detail screen for reviewing a past processing result.
  static const historyDetail = '/history-detail';

  // ── Preview ──────────────────────────────────────────────────────────────
  /// Full-screen face preview with pinch-to-zoom and B&W toggle.
  static const fullScreenPreview = '/full-screen-preview';

  // ── Text Viewer ──────────────────────────────────────────────────────────
  /// Full-screen viewer for OCR-extracted text.
  static const textViewer = '/text-viewer';

  // ── Page definitions ─────────────────────────────────────────────────────

  /// All [GetPage] entries for the application.
  static final pages = <GetPage>[
    GetPage(name: home, page: () => const HomeScreen(), binding: HomeBinding()),
    GetPage(
      name: camera,
      page: () => const CameraScreen(),
      binding: CameraBinding(),
    ),
    GetPage(
      name: processing,
      page: () => const ProcessingScreen(),
      binding: ProcessingBinding(),
    ),
    GetPage(
      name: faceResult,
      page: () => const FaceResultScreen(),
      binding: FaceResultBinding(),
    ),
    GetPage(
      name: documentResult,
      page: () => const DocumentResultScreen(),
      binding: DocumentResultBinding(),
    ),
    GetPage(
      name: historyDetail,
      page: () => const HistoryDetailScreen(),
      binding: HistoryDetailBinding(),
    ),
    GetPage(
      name: fullScreenPreview,
      page: () => const FullScreenPreviewScreen(),
      binding: PreviewBinding(),
    ),
    GetPage(
      name: textViewer,
      page: () => const TextViewerScreen(),
      binding: TextViewerBinding(),
    ),
  ];
}
