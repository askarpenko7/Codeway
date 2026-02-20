import 'package:get/get.dart';

import 'package:application/core/services/file_storage_service.dart';
import 'package:application/features/document_flow/data/services/contrast_enhancement_service.dart';
import 'package:application/features/document_flow/data/services/document_processing_service.dart';
import 'package:application/features/document_flow/data/services/edge_detection_service.dart';
import 'package:application/features/document_flow/data/services/pdf_generation_service.dart';
import 'package:application/features/document_flow/data/services/perspective_transform_service.dart';
import 'package:application/features/document_flow/domain/usecases/recognize_text_usecase.dart';
import 'package:application/features/face_flow/data/services/face_processing_service.dart';
import 'package:application/features/face_flow/domain/usecases/detect_faces_usecase.dart';
import 'package:application/features/processing/data/services/content_detector.dart';
import 'package:application/features/processing/presentation/controllers/processing_controller.dart';

/// Binding that registers processing-related dependencies into the GetX
/// dependency container.
///
/// Registers both the face and document processing pipelines along with the
/// shared [ContentDetector] and [ProcessingController]. The
/// [FileStorageService] is expected to be available from [InitialBinding].
class ProcessingBinding extends Bindings {
  @override
  void dependencies() {
    // -- Face pipeline --------------------------------------------------------
    Get.lazyPut<DetectFacesUseCase>(
      () => DetectFacesUseCase(),
    );

    Get.lazyPut<FaceProcessingService>(
      () => FaceProcessingService(
        detectFacesUseCase: Get.find<DetectFacesUseCase>(),
        fileStorageService: Get.find<FileStorageService>(),
      ),
    );

    // -- Document pipeline ----------------------------------------------------
    Get.lazyPut<RecognizeTextUseCase>(
      () => RecognizeTextUseCase(),
    );

    Get.lazyPut<EdgeDetectionService>(
      () => EdgeDetectionService(),
    );

    Get.lazyPut<PerspectiveTransformService>(
      () => PerspectiveTransformService(),
    );

    Get.lazyPut<ContrastEnhancementService>(
      () => ContrastEnhancementService(),
    );

    Get.lazyPut<PdfGenerationService>(
      () => PdfGenerationService(
        fileStorageService: Get.find<FileStorageService>(),
      ),
    );

    Get.lazyPut<DocumentProcessingService>(
      () => DocumentProcessingService(
        recognizeTextUseCase: Get.find<RecognizeTextUseCase>(),
        edgeDetectionService: Get.find<EdgeDetectionService>(),
        perspectiveTransformService: Get.find<PerspectiveTransformService>(),
        contrastEnhancementService: Get.find<ContrastEnhancementService>(),
        pdfGenerationService: Get.find<PdfGenerationService>(),
        fileStorageService: Get.find<FileStorageService>(),
      ),
    );

    // -- Shared ---------------------------------------------------------------
    Get.lazyPut<ContentDetector>(
      () => ContentDetector(
        detectFacesUseCase: Get.find<DetectFacesUseCase>(),
        recognizeTextUseCase: Get.find<RecognizeTextUseCase>(),
      ),
    );

    // -- Controller -----------------------------------------------------------
    Get.lazyPut<ProcessingController>(
      () => ProcessingController(
        contentDetector: Get.find<ContentDetector>(),
        faceProcessingService: Get.find<FaceProcessingService>(),
        documentProcessingService: Get.find<DocumentProcessingService>(),
      ),
    );
  }
}
