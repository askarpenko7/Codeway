import 'package:get/get.dart';

import 'package:application/core/services/file_storage_service.dart';
import 'package:application/features/history/domain/repositories/history_repository.dart';
import 'package:application/features/history/presentation/controllers/history_detail_controller.dart';

/// Binding that registers [HistoryDetailController] into the GetX dependency
/// container.
///
/// Expects [HistoryRepository] and [FileStorageService] to already be
/// registered (done in [InitialBinding]).
class HistoryDetailBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<HistoryDetailController>(
      () => HistoryDetailController(
        repository: Get.find<HistoryRepository>(),
        fileStorageService: Get.find<FileStorageService>(),
      ),
    );
  }
}
