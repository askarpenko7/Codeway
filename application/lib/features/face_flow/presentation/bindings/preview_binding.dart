import 'package:get/get.dart';

import 'package:application/features/face_flow/presentation/controllers/preview_controller.dart';

/// Binding that registers [PreviewController] into the GetX dependency
/// container.
///
/// No external dependencies are required -- the controller reads image paths
/// directly from [Get.arguments].
class PreviewBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<PreviewController>(() => PreviewController());
  }
}
