import 'package:get/get.dart';

import '../../domain/usecases/detect_content_type.dart';
import '../../domain/usecases/process_document_image.dart';
import '../../domain/usecases/process_face_image.dart';
import '../../presentation/controllers/processing_controller.dart';

class ProcessingBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ProcessingController>(
      () => ProcessingController(
        detectContentType: Get.find<DetectContentType>(),
        processFaceImage: Get.find<ProcessFaceImage>(),
        processDocumentImage: Get.find<ProcessDocumentImage>(),
      ),
      fenix: true,
    );
  }
}

