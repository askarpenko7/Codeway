import 'package:get/get.dart';

import '../../domain/enums/processing_type.dart';
import '../../domain/usecases/detect_content_type.dart';
import '../../domain/usecases/process_document_image.dart';
import '../../domain/usecases/process_face_image.dart';
import '../models/navigation_args.dart';
import '../../app/routes/app_routes.dart';

class ProcessingController extends GetxController {
  ProcessingController({
    required this.detectContentType,
    required this.processFaceImage,
    required this.processDocumentImage,
  });

  final DetectContentType detectContentType;
  final ProcessFaceImage processFaceImage;
  final ProcessDocumentImage processDocumentImage;

  final processStep = 'Preparing...'.obs;
  final progress = 0.0.obs;
  final isProcessing = false.obs;

  final originalPath = RxnString();
  final detectedType = Rxn<ProcessingType>();

  @override
  void onReady() {
    super.onReady();
    final args = Get.arguments;
    if (args is ProcessingArgs) {
      processImage(args.imagePath);
    } else {
      Get.offAllNamed(AppRoutes.home);
    }
  }

  Future<void> processImage(String imagePath) async {
    originalPath.value = imagePath;
    isProcessing.value = true;
    progress.value = 0.05;

    try {
      processStep.value = 'Detecting content...';
      final type = await detectContentType(imagePath);
      detectedType.value = type;
      progress.value = 0.35;

      processStep.value = type == ProcessingType.face
          ? 'Processing faces...'
          : 'Processing document...';

      final record = switch (type) {
        ProcessingType.face => await processFaceImage(imagePath),
        ProcessingType.document => await processDocumentImage(imagePath),
      };

      progress.value = 1.0;
      processStep.value = 'Done';

      Get.offNamed(
        AppRoutes.result,
        arguments: ResultArgs(record: record),
      );
    } catch (e) {
      Get.snackbar('Processing failed', e.toString());
      Get.offAllNamed(AppRoutes.home);
    } finally {
      isProcessing.value = false;
    }
  }
}

