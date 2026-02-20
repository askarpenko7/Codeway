import 'package:get/get.dart';

import 'package:application/core/services/file_storage_service.dart';
import 'package:application/features/history/domain/repositories/history_repository.dart';
import 'package:application/features/document_flow/presentation/controllers/document_result_controller.dart';

/// Binding that registers [DocumentResultController] into the GetX dependency
/// container.
///
/// Expects [HistoryRepository] and [FileStorageService] to already be
/// registered (done in [InitialBinding]).
class DocumentResultBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<DocumentResultController>(
      () => DocumentResultController(
        repository: Get.find<HistoryRepository>(),
        fileStorageService: Get.find<FileStorageService>(),
      ),
    );
  }
}
