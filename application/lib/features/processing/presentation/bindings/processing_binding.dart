import 'package:get/get.dart';

import 'package:application/features/processing/data/services/content_detector.dart';
import 'package:application/features/processing/presentation/controllers/processing_controller.dart';

/// Binding that registers [ProcessingController] and [ContentDetector] into
/// the GetX dependency container.
///
/// [ContentDetector] is registered as a standalone dependency so the controller
/// receives it via constructor injection (testable).
class ProcessingBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ContentDetector>(
      () => ContentDetector(),
    );

    Get.lazyPut<ProcessingController>(
      () => ProcessingController(
        contentDetector: Get.find<ContentDetector>(),
      ),
    );
  }
}
