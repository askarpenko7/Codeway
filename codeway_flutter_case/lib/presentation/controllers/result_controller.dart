import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../data/models/processing_record.dart';
import '../models/navigation_args.dart';
import 'home_controller.dart';

class ResultController extends GetxController {
  final record = Rxn<ProcessingRecord>();

  @override
  void onReady() {
    super.onReady();
    final args = Get.arguments;
    if (args is ResultArgs) {
      record.value = args.record;
    } else if (args is HistoryDetailArgs) {
      record.value = args.record;
    }
  }

  void done() {
    if (Get.isRegistered<HomeController>()) {
      Get.find<HomeController>().load();
    }
    Get.offAllNamed(AppRoutes.home);
  }
}

