import 'package:get/get.dart';

import '../../data/repositories/file_repository.dart';
import '../../data/repositories/history_repository.dart';
import '../../data/services/face_detection_service.dart';
import '../../data/services/image_processing_service.dart';
import '../../data/services/pdf_service.dart';
import '../../data/services/text_recognition_service.dart';
import '../../domain/usecases/detect_content_type.dart';
import '../../domain/usecases/process_document_image.dart';
import '../../domain/usecases/process_face_image.dart';
import '../../presentation/controllers/home_controller.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<HistoryRepository>(() => HistoryRepository(), fenix: true);
    Get.lazyPut<FileRepository>(() => FileRepository(), fenix: true);

    Get.lazyPut<FaceDetectionService>(() => FaceDetectionService(), fenix: true);
    Get.lazyPut<TextRecognitionService>(
      () => TextRecognitionService(),
      fenix: true,
    );
    Get.lazyPut<ImageProcessingService>(
      () => ImageProcessingService(fileRepository: Get.find()),
      fenix: true,
    );
    Get.lazyPut<PdfService>(() => PdfService(), fenix: true);

    Get.lazyPut<DetectContentType>(
      () => DetectContentType(
        faceDetectionService: Get.find(),
        textRecognitionService: Get.find(),
      ),
      fenix: true,
    );
    Get.lazyPut<ProcessFaceImage>(
      () => ProcessFaceImage(
        imageProcessingService: Get.find(),
        historyRepository: Get.find(),
      ),
      fenix: true,
    );
    Get.lazyPut<ProcessDocumentImage>(
      () => ProcessDocumentImage(
        pdfService: Get.find(),
        imageProcessingService: Get.find(),
        historyRepository: Get.find(),
      ),
      fenix: true,
    );

    Get.lazyPut<HomeController>(
      () => HomeController(historyRepository: Get.find()),
      fenix: true,
    );
  }
}

