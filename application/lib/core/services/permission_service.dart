import 'package:permission_handler/permission_handler.dart'
    as permission_handler;

/// Service for requesting and checking runtime permissions.
///
/// While the `camera` plugin triggers its own permission dialog on first use,
/// this service is useful for:
/// - Pre-checking permission status before navigating to the camera screen
/// - Providing the "Open Settings" recovery flow when permission is permanently
///   denied (the camera-no-permission screen)
/// - Requesting photo library access for the image picker flow
class PermissionService {
  /// Requests camera permission and returns whether it was granted.
  ///
  /// Returns `true` if the permission is [PermissionStatus.granted] or
  /// [PermissionStatus.limited]. Returns `false` for any other status
  /// (denied, permanently denied, restricted).
  Future<bool> requestCamera() async {
    final status = await permission_handler.Permission.camera.request();
    return status.isGranted || status.isLimited;
  }

  /// Requests photo library permission and returns whether it was granted.
  ///
  /// Returns `true` if the permission is [PermissionStatus.granted] or
  /// [PermissionStatus.limited]. Returns `false` for any other status
  /// (denied, permanently denied, restricted).
  Future<bool> requestPhotos() async {
    final status = await permission_handler.Permission.photos.request();
    return status.isGranted || status.isLimited;
  }

  /// Opens the OS-level app settings page so the user can manually grant
  /// permissions that were previously denied.
  Future<void> openAppSettings() async {
    await permission_handler.openAppSettings();
  }
}
