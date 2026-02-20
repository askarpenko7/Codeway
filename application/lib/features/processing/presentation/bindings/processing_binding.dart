import 'package:get/get.dart';

import 'package:application/core/services/file_storage_service.dart';
import 'package:application/features/face_flow/data/services/face_processing_service.dart';
import 'package:application/features/face_flow/domain/usecases/detect_faces_usecase.dart';
import 'package:application/features/processing/data/services/content_detector.dart';
import 'package:application/features/processing/presentation/controllers/processing_controller.dart';

/// Binding that registers processing-related dependencies into the GetX
/// dependency container.
///
/// Registers [ContentDetector], [DetectFacesUseCase], [FaceProcessingService],
/// and [ProcessingController]. The [FileStorageService] is expected to be
/// available from [InitialBinding].
class ProcessingBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ContentDetector>(
      () => ContentDetector(),
    );

    Get.lazyPut<DetectFacesUseCase>(
      () => DetectFacesUseCase(),
    );

    Get.lazyPut<FaceProcessingService>(
      () => FaceProcessingService(
        detectFacesUseCase: Get.find<DetectFacesUseCase>(),
        fileStorageService: Get.find<FileStorageService>(),
      ),
    );

    Get.lazyPut<ProcessingController>(
      () => ProcessingController(
        contentDetector: Get.find<ContentDetector>(),
        faceProcessingService: Get.find<FaceProcessingService>(),
      ),
    );
  }
}
