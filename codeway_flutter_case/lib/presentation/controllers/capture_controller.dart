import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../app/routes/app_routes.dart';
import '../models/navigation_args.dart';

class CaptureController extends GetxController {
  final ImagePicker _picker = ImagePicker();

  Future<void> pickFromCamera() async {
    final status = await Permission.camera.request();
    if (!status.isGranted) return;

    final file = await _picker.pickImage(source: ImageSource.camera);
    if (file == null) return;

    Get.offNamed(
      AppRoutes.processing,
      arguments: ProcessingArgs(imagePath: file.path),
    );
  }

  Future<void> pickFromGallery() async {
    final status = await Permission.photos.request();
    if (!status.isGranted) return;

    final file = await _picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;

    Get.offNamed(
      AppRoutes.processing,
      arguments: ProcessingArgs(imagePath: file.path),
    );
  }
}

