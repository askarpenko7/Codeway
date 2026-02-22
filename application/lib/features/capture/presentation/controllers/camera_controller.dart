import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import 'package:application/app/routes.dart';
import 'package:application/core/services/permission_service.dart';
import 'package:application/features/capture/data/services/realtime_detection_service.dart';
import 'package:application/features/capture/presentation/controllers/detection_overlay_stabilizer.dart';

/// Controller for the camera capture screen.
///
/// Named `AppCameraController` to avoid conflict with the `camera` package's
/// own [CameraController].
///
/// Manages camera lifecycle (initialization, preview, disposal), flash mode,
/// front/back camera switching, picture capture, permission state, and
/// real-time face detection overlay.
class AppCameraController extends GetxController with WidgetsBindingObserver {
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

  /// Whether a permission request is currently in progress.
  final RxBool isRequestingPermission = false.obs;

  /// Whether the last camera initialization attempt failed.
  final RxBool hasInitError = false.obs;

  /// Whether the flash/torch is currently on.
  final RxBool isFlashOn = false.obs;

  /// Whether the front-facing camera is currently selected.
  final RxBool isFrontCamera = false.obs;

  /// Whether a picture capture is currently in progress (prevents double-taps).
  final RxBool isCapturing = false.obs;

  /// Bounding boxes of detected overlays in camera sensor coordinates.
  ///
  /// Updated in real-time by [_onCameraFrame]. The camera screen transforms
  /// these to screen coordinates before drawing the overlay.
  final RxList<Rect> detectedFaces = <Rect>[].obs;

  /// Whether the overlay should be visible.
  ///
  /// Kept separate from [detectedFaces] to avoid quick fade in/out jitter
  /// when detections briefly drop for a frame or two.
  final RxBool isOverlayVisible = false.obs;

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

  /// The currently active [CameraDescription].
  CameraDescription? _activeCamera;

  /// Returns the currently active camera description.
  ///
  /// Used by the camera screen for coordinate mapping (sensor orientation).
  CameraDescription? get activeCamera => _activeCamera;

  /// Service that runs ML Kit face detection on camera frames.
  RealtimeDetectionService? _detectionService;

  /// Temporal stabilizer tuned for face detections (faster response).
  final DetectionOverlayStabilizer _faceOverlayStabilizer =
      DetectionOverlayStabilizer.facePreset();

  /// Temporal stabilizer tuned for text/document detections (stronger damping).
  final DetectionOverlayStabilizer _textOverlayStabilizer =
      DetectionOverlayStabilizer.textPreset();

  /// Last non-null detector mode received from the service.
  RealtimeDetectionMode _lastRawDetectionMode = RealtimeDetectionMode.none;

  /// Last mode currently rendered on screen.
  RealtimeDetectionMode _lastVisibleOverlayMode = RealtimeDetectionMode.none;

  /// Delay before hiding overlay on empty detections.
  Timer? _overlayHideTimer;

  static const Duration _overlayHideDelay = Duration(milliseconds: 280);

  /// Whether the image stream is currently active.
  bool _isStreaming = false;

  /// Tracks whether the camera was active or initializing before the app went
  /// to background. This prevents the lifecycle handler from interfering with
  /// the initial permission request flow, where the system permission dialog
  /// causes inactive/resumed transitions before the camera has ever been set up.
  bool _wasCameraActiveBeforePause = false;

  /// Whether the camera controller is currently disposing.
  ///
  /// Used to avoid re-initializing the camera while the previous controller is
  /// still releasing resources (e.g. fast lock/unlock cycles).
  bool _isDisposing = false;

  /// Whether a resume-triggered initialization is pending while disposal runs.
  bool _pendingResumeInit = false;

  /// Whether a camera initialization is currently in progress.
  final RxBool isInitializing = false.obs;

  /// Debounce timer used to treat `inactive` as a transient lifecycle state.
  ///
  /// iOS can emit `inactive` during brief transitions (permission sheets,
  /// Control Center, quick lock/unlock). We delay disposal and cancel if the
  /// app returns quickly to avoid unnecessary teardown/reinit loops.
  Timer? _inactiveDisposeDebounce;

  static const Duration _inactiveDisposeDelay = Duration(milliseconds: 350);

  /// Monotonic counter used to invalidate in-flight init calls.
  int _initGeneration = 0;

  void _log(String message) {
    if (!(kDebugMode || kProfileMode)) return;
    final timestamp = DateTime.now().toIso8601String();
    debugPrint(
      '[AppCameraController] $timestamp $message | '
      'init=${isInitialized.value}, '
      'initing=${isInitializing.value}, '
      'reqPerm=${isRequestingPermission.value}, '
      'err=${hasInitError.value}, '
      'disposing=$_isDisposing, '
      'gen=$_initGeneration, '
      'pending=$_pendingResumeInit, '
      'inactiveDebounce=${_inactiveDisposeDebounce != null}',
    );
  }

  void _logError(String context, Object error, StackTrace stackTrace) {
    if (!(kDebugMode || kProfileMode)) return;
    final timestamp = DateTime.now().toIso8601String();
    final firstLine = stackTrace.toString().split('\n').first;
    debugPrint(
      '[AppCameraController] $timestamp ERROR $context: $error | $firstLine',
    );
  }

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  @override
  void onInit() {
    super.onInit();
    _log('onInit');
    WidgetsBinding.instance.addObserver(this);
    _detectionService = RealtimeDetectionService();
    _checkPermissionAndInit();
  }

  @override
  void onClose() {
    _log('onClose');
    WidgetsBinding.instance.removeObserver(this);
    _cancelInactiveDisposeDebounce(reason: 'onClose');
    _cancelOverlayHideTimer();
    _pendingResumeInit = false;
    _disposeCamera();
    _detectionService?.dispose();
    _detectionService = null;
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _log('lifecycle changed: $state');
    switch (state) {
      case AppLifecycleState.resumed:
        _cancelInactiveDisposeDebounce(reason: 'resumed');
        _handleAppResumed();
        return;
      case AppLifecycleState.inactive:
        _handleAppInactive();
        return;
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        _cancelInactiveDisposeDebounce(reason: '$state');
        _handleAppPaused(trigger: '$state');
        return;
    }
  }

  void _handleAppInactive() {
    _log('handleAppInactive start');
    _scheduleInactiveDisposeDebounce();
  }

  void _scheduleInactiveDisposeDebounce() {
    _inactiveDisposeDebounce?.cancel();

    final wasActive = _cameraController != null || isInitializing.value;
    _wasCameraActiveBeforePause = wasActive;
    _log(
      'inactive debounce decision: '
      'wasActive=$wasActive pausedByRoute=$_pausedByRoute',
    );

    if (!wasActive || _pausedByRoute) {
      return;
    }

    _inactiveDisposeDebounce = Timer(_inactiveDisposeDelay, () {
      final lifecycleState = WidgetsBinding.instance.lifecycleState;
      final canDispose =
          lifecycleState != AppLifecycleState.resumed &&
          !_pausedByRoute &&
          (_cameraController != null || isInitializing.value);

      _log(
        'inactive debounce fired: '
        'lifecycle=$lifecycleState canDispose=$canDispose',
      );
      _inactiveDisposeDebounce = null;

      if (canDispose) {
        _handleAppPaused(trigger: 'inactive-debounce');
      } else {
        _log('inactive debounce skipped dispose');
      }
    });
    _log(
      'inactive debounce scheduled: '
      '${_inactiveDisposeDelay.inMilliseconds}ms',
    );
  }

  void _cancelInactiveDisposeDebounce({required String reason}) {
    if (_inactiveDisposeDebounce == null) return;
    _inactiveDisposeDebounce?.cancel();
    _inactiveDisposeDebounce = null;
    _log('inactive debounce cancelled: $reason');
  }

  void _handleAppPaused({required String trigger}) {
    // Only dispose and mark for reinit if the camera was actually active.
    // This avoids interfering with the initial permission request flow,
    // where the system dialog triggers inactive/resumed transitions before
    // the camera has ever been initialized.
    _log('handleAppPaused start: trigger=$trigger');
    _wasCameraActiveBeforePause =
        _cameraController != null || isInitializing.value || _pendingResumeInit;
    _log(
      'handleAppPaused decision: '
      'wasActive=$_wasCameraActiveBeforePause pausedByRoute=$_pausedByRoute',
    );
    if (_wasCameraActiveBeforePause) {
      _disposeCamera();
    }
  }

  void _handleAppResumed() {
    _log(
      'handleAppResumed start: pausedByRoute=$_pausedByRoute, '
      'wasActive=$_wasCameraActiveBeforePause',
    );
    // Do not re-init if the camera was paused because a route was pushed
    // on top -- the camera screen is still not visible.
    final shouldReinit =
        !_pausedByRoute &&
        !isInitialized.value &&
        !isInitializing.value &&
        !isRequestingPermission.value &&
        (_wasCameraActiveBeforePause ||
            (hasPermission.value && _cameraController == null));

    _log(
      'handleAppResumed decision: '
      'shouldReinit=$shouldReinit hasPermission=${hasPermission.value}',
    );

    if (!shouldReinit) {
      if (_pausedByRoute) {
        _wasCameraActiveBeforePause = false;
      }
      return;
    }

    _wasCameraActiveBeforePause = false;
    if (_isDisposing) {
      _pendingResumeInit = true;
      _log('handleAppResumed deferred: dispose in progress');
      return;
    }
    _recheckPermissionAndInit();
  }

  // ---------------------------------------------------------------------------
  // Permission & initialization
  // ---------------------------------------------------------------------------

  /// Checks camera permission and initializes the camera if granted.
  Future<void> _checkPermissionAndInit() async {
    _log('checkPermission start');
    isRequestingPermission.value = true;
    try {
      final granted = await _permissionService.requestCamera();
      hasPermission.value = granted;
      if (granted) {
        _log('checkPermission granted');
        await _initCamera();
      } else {
        hasInitError.value = false;
        _log('checkPermission denied');
      }
    } catch (error, stackTrace) {
      hasPermission.value = false;
      hasInitError.value = true;
      _logError('checkPermission', error, stackTrace);
    } finally {
      isRequestingPermission.value = false;
    }
  }

  /// Re-checks camera permission after the app resumes from background.
  ///
  /// If the user revoked camera permission while the app was backgrounded
  /// (e.g. via device Settings), calling [_initCamera] without a permission
  /// check would crash the app on iOS (SIGKILL). This method gates
  /// reinitialization on a fresh permission check.
  Future<void> _recheckPermissionAndInit() async {
    _log('recheckPermission start');
    isRequestingPermission.value = true;
    try {
      final granted = await _permissionService.requestCamera();
      hasPermission.value = granted;
      if (granted) {
        _log('recheckPermission granted');
        await _initCamera();
      } else {
        hasInitError.value = false;
        _log('recheckPermission denied');
      }
    } catch (error, stackTrace) {
      hasPermission.value = false;
      hasInitError.value = true;
      _logError('recheckPermission', error, stackTrace);
    } finally {
      isRequestingPermission.value = false;
    }
  }

  /// Initializes the camera with the currently selected lens direction.
  Future<void> _initCamera() async {
    if (isInitializing.value) {
      _log('initCamera skipped');
      return;
    }
    if (_isDisposing) {
      _pendingResumeInit = true;
      _log('initCamera deferred: dispose in progress');
      return;
    }
    isInitializing.value = true;
    hasInitError.value = false;
    final initGeneration = ++_initGeneration;
    _log('initCamera start: gen=$initGeneration');

    try {
      _cameras = await availableCameras();
      _log('initCamera cameras found: ${_cameras.length}');
      if (_cameras.isEmpty) {
        _log('initCamera abort: no cameras available');
        if (initGeneration == _initGeneration) {
          hasInitError.value = true;
        }
        return;
      }

      final direction = isFrontCamera.value
          ? CameraLensDirection.front
          : CameraLensDirection.back;

      final camera =
          _cameras.firstWhereOrNull((c) => c.lensDirection == direction) ??
          _cameras.first;

      _activeCamera = camera;
      _log('initCamera selected: ${camera.lensDirection} ${camera.name}');

      final controller = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21,
      );
      _cameraController = controller;

      await controller.initialize();
      try {
        await controller.lockCaptureOrientation(DeviceOrientation.portraitUp);
      } catch (error, stackTrace) {
        _logError('lockCaptureOrientation', error, stackTrace);
      }
      _log('initCamera controller initialized');

      if (isClosed ||
          _isDisposing ||
          _cameraController != controller ||
          initGeneration != _initGeneration) {
        _log('initCamera aborted after init: state changed');
        await controller.dispose();
        return;
      }

      isInitialized.value = true;
      _log('initCamera complete');

      // Start the real-time face detection image stream.
      _startImageStream();
    } catch (error, stackTrace) {
      _logError('initCamera', error, stackTrace);
      if (initGeneration == _initGeneration) {
        isInitialized.value = false;
        hasInitError.value = true;
      }
    } finally {
      if (initGeneration == _initGeneration) {
        isInitializing.value = false;
        _log('initCamera end');
      }
    }
  }

  /// Disposes the current camera controller and resets state.
  ///
  /// Explicitly turns off the flash before disposal to prevent the torch
  /// from staying on after navigating away from the camera screen.
  Future<void> _disposeCamera() async {
    if (_isDisposing) {
      _log('disposeCamera skipped');
      return;
    }
    _log('disposeCamera start');
    _isDisposing = true;
    _initGeneration++;
    isInitializing.value = false;

    // Mark as not initialized immediately so resume logic can trigger re-init
    // even if disposal is still in progress.
    isInitialized.value = false;

    // Stop image stream before disposing the camera.
    await _stopImageStream();
    _faceOverlayStabilizer.reset();
    _textOverlayStabilizer.reset();
    _cancelOverlayHideTimer();
    _lastRawDetectionMode = RealtimeDetectionMode.none;
    _lastVisibleOverlayMode = RealtimeDetectionMode.none;
    isOverlayVisible.value = false;
    detectedFaces.value = <Rect>[];

    // Turn off flash/torch before disposing to prevent it staying on.
    final controller = _cameraController;
    if (isFlashOn.value && controller != null) {
      try {
        await controller.setFlashMode(FlashMode.off);
      } catch (error, stackTrace) {
        _logError('disposeCamera flash off', error, stackTrace);
        // Ignore errors -- the camera may already be in a bad state.
      }
    }
    isFlashOn.value = false;

    if (controller != null) {
      try {
        await controller.unlockCaptureOrientation();
      } catch (error, stackTrace) {
        _logError('unlockCaptureOrientation', error, stackTrace);
      }
    }

    // Prevent UI from attempting to build with a disposed controller.
    _cameraController = null;
    _activeCamera = null;
    await controller?.dispose();

    _isDisposing = false;
    _log('disposeCamera end');

    if (_pendingResumeInit && !isClosed) {
      _pendingResumeInit = false;
      _log('disposeCamera pending resume -> reinit');
      await _recheckPermissionAndInit();
    }
  }

  // ---------------------------------------------------------------------------
  // Real-time face detection
  // ---------------------------------------------------------------------------

  /// Starts the camera image stream and feeds frames to the detection service.
  void _startImageStream() {
    if (_cameraController == null || _isStreaming) {
      _log('startImageStream skipped');
      return;
    }

    try {
      _cameraController!.startImageStream(_onCameraFrame);
      _isStreaming = true;
      _log('startImageStream started');
    } catch (error, stackTrace) {
      _logError('startImageStream', error, stackTrace);
      // Some devices may not support image streaming; fail gracefully.
    }
  }

  /// Stops the camera image stream.
  Future<void> _stopImageStream() async {
    if (!_isStreaming || _cameraController == null) {
      _log('stopImageStream skipped');
      return;
    }

    try {
      await _cameraController!.stopImageStream();
      _log('stopImageStream stopped');
    } catch (error, stackTrace) {
      _logError('stopImageStream', error, stackTrace);
      // Ignore -- camera may already be in a bad state.
    }
    _isStreaming = false;
  }

  /// Callback for each camera frame from the image stream.
  ///
  /// The [RealtimeDetectionService] internally throttles by returning `null`
  /// while a previous detection is in progress. Stable overlays are produced by
  /// mode-specific stabilizers to reduce per-frame jitter/flicker.
  void _onCameraFrame(CameraImage image) {
    final service = _detectionService;
    final camera = _activeCamera;
    if (service == null || camera == null) return;

    service.detect(image, camera.sensorOrientation).then((result) {
      // Only update if the controller is still alive (not disposed).
      if (isClosed || result == null) {
        return;
      }

      final stabilizedDetections = _stabilizeDetections(result);
      if (stabilizedDetections.isEmpty) {
        _scheduleOverlayHide();
        return;
      }

      _cancelOverlayHideTimer();
      isOverlayVisible.value = true;

      final modeChanged = _lastVisibleOverlayMode != result.mode;
      if (modeChanged ||
          _hasMeaningfulDetectionChange(
            stabilizedDetections,
            mode: result.mode,
          )) {
        detectedFaces.value = stabilizedDetections;
      }
      _lastVisibleOverlayMode = result.mode;
    });
  }

  List<Rect> _stabilizeDetections(RealtimeDetectionResult result) {
    switch (result.mode) {
      case RealtimeDetectionMode.face:
        if (_lastRawDetectionMode != RealtimeDetectionMode.face) {
          _textOverlayStabilizer.reset();
        }
        _lastRawDetectionMode = RealtimeDetectionMode.face;
        return _faceOverlayStabilizer.update(result.rects);
      case RealtimeDetectionMode.text:
        if (_lastRawDetectionMode != RealtimeDetectionMode.text) {
          _faceOverlayStabilizer.reset();
        }
        _lastRawDetectionMode = RealtimeDetectionMode.text;
        return _textOverlayStabilizer.update(result.rects);
      case RealtimeDetectionMode.none:
        if (_lastRawDetectionMode == RealtimeDetectionMode.face) {
          return _faceOverlayStabilizer.update(const <Rect>[]);
        }
        if (_lastRawDetectionMode == RealtimeDetectionMode.text) {
          return _textOverlayStabilizer.update(const <Rect>[]);
        }
        return const <Rect>[];
    }
  }

  void _scheduleOverlayHide() {
    if (_overlayHideTimer != null) {
      return;
    }

    _overlayHideTimer = Timer(_overlayHideDelay, () {
      _overlayHideTimer = null;
      isOverlayVisible.value = false;
      _lastVisibleOverlayMode = RealtimeDetectionMode.none;
    });
  }

  void _cancelOverlayHideTimer() {
    _overlayHideTimer?.cancel();
    _overlayHideTimer = null;
  }

  bool _hasMeaningfulDetectionChange(
    List<Rect> nextRects, {
    required RealtimeDetectionMode mode,
  }) {
    final current = detectedFaces;
    if (current.length != nextRects.length) {
      return true;
    }

    final epsilon = mode == RealtimeDetectionMode.text ? 2.5 : 1.0;
    for (var i = 0; i < current.length; i++) {
      if (!_isRectApproximatelyEqual(current[i], nextRects[i], epsilon)) {
        return true;
      }
    }
    return false;
  }

  bool _isRectApproximatelyEqual(Rect a, Rect b, double epsilon) {
    return (a.left - b.left).abs() <= epsilon &&
        (a.top - b.top).abs() <= epsilon &&
        (a.right - b.right).abs() <= epsilon &&
        (a.bottom - b.bottom).abs() <= epsilon;
  }

  // ---------------------------------------------------------------------------
  // Route visibility
  // ---------------------------------------------------------------------------

  /// Whether the camera was paused due to a route being pushed on top.
  ///
  /// Distinct from [_wasCameraActiveBeforePause] (which tracks app lifecycle).
  /// This prevents the app-lifecycle resumed handler from re-initializing the
  /// camera while the screen is still covered by another route.
  bool _pausedByRoute = false;

  /// Pauses the camera when the screen is covered by another route.
  ///
  /// Disposes the camera hardware to free system resources while the camera
  /// screen is not visible. Called by the route-aware wrapper in [CameraScreen]
  /// when a new route is pushed on top.
  void pauseCamera() {
    _log('pauseCamera called');
    if (_cameraController != null) {
      _pausedByRoute = true;
      // Clear the lifecycle flag so that didChangeAppLifecycleState.resumed
      // does NOT re-init the camera while the screen is still covered.
      _wasCameraActiveBeforePause = false;
      _disposeCamera();
    }
  }

  /// Resumes the camera when the screen becomes visible again after a route
  /// above it is popped (e.g. iOS swipe-back gesture).
  ///
  /// Re-checks permission (in case the user revoked it while away) and
  /// re-initializes the camera hardware. Called by the route-aware wrapper
  /// in [CameraScreen] when the covering route is popped.
  void resumeCamera() {
    _log('resumeCamera called');
    _pausedByRoute = false;
    if (!isInitialized.value) {
      if (_isDisposing) {
        _pendingResumeInit = true;
        _log('resumeCamera deferred: dispose in progress');
        return;
      }
      _recheckPermissionAndInit();
    }
  }

  /// Forces a permission re-check and camera re-initialization.
  ///
  /// Used by the UI retry state when the camera fails to start.
  void retryInit() {
    _log('retryInit called');
    hasInitError.value = false;
    if (_isDisposing) {
      _pendingResumeInit = true;
      _log('retryInit deferred: dispose in progress');
      return;
    }
    _recheckPermissionAndInit();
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
    } catch (error, stackTrace) {
      _logError('turnOffFlash', error, stackTrace);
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
    } catch (error, stackTrace) {
      _logError('toggleFlash', error, stackTrace);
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
  /// Stops the image stream before capture (camera plugin requirement) and
  /// restarts it afterwards.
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
      // Stop image stream before capture (camera plugin requirement).
      await _stopImageStream();
      _faceOverlayStabilizer.reset();
      _textOverlayStabilizer.reset();
      _cancelOverlayHideTimer();
      _lastRawDetectionMode = RealtimeDetectionMode.none;
      _lastVisibleOverlayMode = RealtimeDetectionMode.none;
      isOverlayVisible.value = false;
      detectedFaces.value = <Rect>[];

      // Ensure flash mode is set before capture (torch vs auto/off).
      await _cameraController!.setFlashMode(
        isFlashOn.value ? FlashMode.torch : FlashMode.off,
      );

      final xFile = await _cameraController!.takePicture();

      // Turn off flash immediately after capture so the torch does not stay
      // on while the caller navigates to the processing screen.
      await _turnOffFlash();

      return xFile.path;
    } catch (error, stackTrace) {
      _logError('takePicture', error, stackTrace);
      return null;
    } finally {
      isCapturing.value = false;

      // Restart the image stream so detection resumes if the user stays
      // on the camera screen (e.g. capture failed).
      _startImageStream();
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
