import 'package:camera/camera.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import 'package:application/app/routes.dart';
import 'package:application/core/services/permission_service.dart';

/// Controller for the camera capture screen.
///
/// Named `AppCameraController` to avoid conflict with the `camera` package's
/// own [CameraController].
///
/// Manages camera lifecycle (initialization, preview, disposal), flash mode,
/// front/back camera switching, picture capture, and permission state.
class AppCameraController extends GetxController {
  AppCameraController({required PermissionService permissionService})
    : _permissionService = permissionService;

  final PermissionService _permissionService;

  // ---------------------------------------------------------------------------
  // Reactive state
  // ---------------------------------------------------------------------------

  /// Whether the camera has been initialized and is ready to preview.
  final RxBool isInitialized = false.obs;

  /// Whether camera permission has been granted.
  final RxBool hasPermission = false.obs;

  /// Whether the flash/torch is currently on.
  final RxBool isFlashOn = false.obs;

  /// Whether the front-facing camera is currently selected.
  final RxBool isFrontCamera = false.obs;

  /// Whether a picture capture is currently in progress (prevents double-taps).
  final RxBool isCapturing = false.obs;

  // ---------------------------------------------------------------------------
  // Internal state
  // ---------------------------------------------------------------------------

  /// The active camera controller from the `camera` package.
  CameraController? _cameraController;

  /// Returns the active [CameraController] for the preview widget.
  ///
  /// Callers should check [isInitialized] before accessing this.
  CameraController? get cameraController => _cameraController;

  /// All available cameras on the device.
  List<CameraDescription> _cameras = [];

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  @override
  void onInit() {
    super.onInit();
    _checkPermissionAndInit();
  }

  @override
  void onClose() {
    _disposeCamera();
    super.onClose();
  }

  // ---------------------------------------------------------------------------
  // Permission & initialization
  // ---------------------------------------------------------------------------

  /// Checks camera permission and initializes the camera if granted.
  Future<void> _checkPermissionAndInit() async {
    final granted = await _permissionService.requestCamera();
    hasPermission.value = granted;
    if (granted) {
      await _initCamera();
    }
  }

  /// Initializes the camera with the currently selected lens direction.
  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) return;

      final direction = isFrontCamera.value
          ? CameraLensDirection.front
          : CameraLensDirection.back;

      final camera =
          _cameras.firstWhereOrNull((c) => c.lensDirection == direction) ??
          _cameras.first;

      _cameraController = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await _cameraController!.initialize();
      isInitialized.value = true;
    } catch (_) {
      isInitialized.value = false;
    }
  }

  /// Disposes the current camera controller and resets state.
  ///
  /// Explicitly turns off the flash before disposal to prevent the torch
  /// from staying on after navigating away from the camera screen.
  Future<void> _disposeCamera() async {
    isInitialized.value = false;

    // Turn off flash/torch before disposing to prevent it staying on.
    if (isFlashOn.value && _cameraController != null) {
      try {
        await _cameraController!.setFlashMode(FlashMode.off);
      } catch (_) {
        // Ignore errors -- the camera may already be in a bad state.
      }
    }
    isFlashOn.value = false;

    await _cameraController?.dispose();
    _cameraController = null;
  }

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------

  /// Turns off the flash/torch immediately.
  ///
  /// Must be called **before** any navigation away from the camera screen,
  /// because GetX may not invoke [onClose] immediately when using
  /// `Get.toNamed`, leaving the torch physically on.
  Future<void> _turnOffFlash() async {
    if (!isFlashOn.value || _cameraController == null) return;
    try {
      await _cameraController!.setFlashMode(FlashMode.off);
    } catch (_) {
      // Ignore -- camera may already be releasing.
    }
    isFlashOn.value = false;
  }

  /// Toggles the flash between on and off.
  ///
  /// Only works when the camera is initialized and the back camera is active
  /// (most front cameras do not support torch).
  Future<void> toggleFlash() async {
    if (_cameraController == null || !isInitialized.value) return;

    final newFlash = !isFlashOn.value;
    try {
      await _cameraController!.setFlashMode(
        newFlash ? FlashMode.torch : FlashMode.off,
      );
      isFlashOn.value = newFlash;
    } catch (_) {
      // Silently ignore -- some devices/cameras do not support flash.
    }
  }

  /// Switches between the front and back cameras.
  Future<void> flipCamera() async {
    if (_cameras.length < 2) return;

    isFrontCamera.value = !isFrontCamera.value;
    // Turn off flash when switching to front camera.
    isFlashOn.value = false;

    await _disposeCamera();
    await _initCamera();
  }

  /// Takes a picture and returns the file path.
  ///
  /// Returns `null` if the camera is not ready or capture fails.
  Future<String?> takePicture() async {
    if (_cameraController == null ||
        !isInitialized.value ||
        isCapturing.value) {
      return null;
    }

    isCapturing.value = true;
    try {
      // Ensure flash mode is set before capture (torch vs auto/off).
      await _cameraController!.setFlashMode(
        isFlashOn.value ? FlashMode.torch : FlashMode.off,
      );

      final xFile = await _cameraController!.takePicture();

      // Turn off flash immediately after capture so the torch does not stay
      // on while the caller navigates to the processing screen.
      await _turnOffFlash();

      return xFile.path;
    } catch (_) {
      return null;
    } finally {
      isCapturing.value = false;
    }
  }

  /// Opens the system image picker (gallery) and navigates to the processing
  /// screen if an image is selected.
  Future<void> pickFromGallery() async {
    // Turn off flash before opening picker / navigating away.
    await _turnOffFlash();

    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      Get.toNamed(AppRoutes.processing, arguments: image.path);
    }
  }

  /// Opens the OS-level app settings so the user can manually grant camera
  /// permission.
  Future<void> openSettings() async {
    await _permissionService.openAppSettings();
  }
}
