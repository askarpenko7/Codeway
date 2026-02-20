import 'package:get/get.dart';

import 'package:application/core/services/file_storage_service.dart';
import 'package:application/features/history/domain/repositories/history_repository.dart';
import 'package:application/features/history/presentation/controllers/home_controller.dart';

/// Binding that registers [HomeController] into the GetX dependency container.
///
/// Expects [HistoryRepository] and [FileStorageService] to already be
/// registered (done in [InitialBinding]).
class HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<HomeController>(
      () => HomeController(
        repository: Get.find<HistoryRepository>(),
        fileStorageService: Get.find<FileStorageService>(),
      ),
      fenix: true,
    );
  }
}
