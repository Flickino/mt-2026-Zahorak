import 'package:permission_handler/permission_handler.dart';

enum CameraAccess {
  granted,

  /// Používateľ odmietol, dá sa opýtať znova.
  denied,

  /// Odmietnuté natrvalo („Nepýtať sa znova“) – iba cez nastavenia telefónu.
  permanentlyDenied,
}

/// Povolenie kamery (Android runtime permission).
class CameraPermission {
  const CameraPermission();

  Future<CameraAccess> check() async => _map(await Permission.camera.status);

  Future<CameraAccess> request() async =>
      _map(await Permission.camera.request());

  /// Otvorí nastavenia appky, kde sa dá kamera povoliť ručne.
  Future<bool> openSettings() => openAppSettings();

  static CameraAccess _map(PermissionStatus status) {
    if (status.isGranted || status.isLimited) return CameraAccess.granted;
    if (status.isPermanentlyDenied || status.isRestricted) {
      return CameraAccess.permanentlyDenied;
    }
    return CameraAccess.denied;
  }
}
