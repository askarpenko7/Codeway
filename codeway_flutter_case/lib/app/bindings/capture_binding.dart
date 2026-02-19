import 'package:get/get.dart';

import '../../presentation/controllers/capture_controller.dart';

class CaptureBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CaptureController>(() => CaptureController(), fenix: true);
  }
}

