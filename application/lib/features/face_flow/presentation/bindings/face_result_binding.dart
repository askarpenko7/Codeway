import 'package:get/get.dart';

import 'package:application/core/services/file_storage_service.dart';
import 'package:application/features/history/domain/repositories/history_repository.dart';
import 'package:application/features/face_flow/presentation/controllers/face_result_controller.dart';

/// Binding that registers [FaceResultController] into the GetX dependency
/// container.
///
/// Expects [HistoryRepository] and [FileStorageService] to already be
/// registered (done in [InitialBinding]).
class FaceResultBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<FaceResultController>(
      () => FaceResultController(
        repository: Get.find<HistoryRepository>(),
        fileStorageService: Get.find<FileStorageService>(),
      ),
    );
  }
}
