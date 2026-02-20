import 'package:get/get.dart';

import 'package:application/core/services/permission_service.dart';
import 'package:application/features/capture/presentation/controllers/camera_controller.dart';

/// Binding that registers [AppCameraController] into the GetX dependency
/// container.
///
/// Expects [PermissionService] to already be registered (done in
/// [InitialBinding]).
class CameraBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AppCameraController>(
      () => AppCameraController(
        permissionService: Get.find<PermissionService>(),
      ),
    );
  }
}
