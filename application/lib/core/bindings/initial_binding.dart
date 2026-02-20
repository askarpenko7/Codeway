import 'package:get/get.dart';
import 'package:hive/hive.dart';

import 'package:application/core/services/file_storage_service.dart';
import 'package:application/core/services/permission_service.dart';
import 'package:application/features/history/data/models/history_item_model.dart';
import 'package:application/features/history/data/repositories/history_repository_impl.dart';
import 'package:application/features/history/domain/repositories/history_repository.dart';

/// Registers core application services into the GetX dependency container.
///
/// This binding is set as [GetMaterialApp.initialBinding] so that all
/// services are available from the very first frame. It expects the
/// [Box<HistoryItemModel>] to already be registered in GetX DI (done in
/// `main.dart` before `runApp`).
class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<HistoryRepository>(
      () => HistoryRepositoryImpl(Get.find<Box<HistoryItemModel>>()),
      fenix: true,
    );

    Get.lazyPut<FileStorageService>(
      () => FileStorageService(),
      fenix: true,
    );

    Get.lazyPut<PermissionService>(
      () => PermissionService(),
      fenix: true,
    );
  }
}
