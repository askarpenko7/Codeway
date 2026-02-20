import 'package:get/get.dart';

import 'package:application/features/document_flow/presentation/controllers/text_viewer_controller.dart';

/// Binding that registers [TextViewerController] into the GetX dependency
/// container.
class TextViewerBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<TextViewerController>(() => TextViewerController());
  }
}
