import 'package:permission_handler/permission_handler.dart';

class SmsPermissionService {
  // Check if SMS permission is granted
  Future<bool> hasPermission() async {
    final status = await Permission.sms.status;
    return status.isGranted;
  }

  // Request SMS permission
  Future<bool> requestPermission() async {
    final status = await Permission.sms.request();
    return status.isGranted;
  }

  // Check if permission is permanently denied
  Future<bool> isPermanentlyDenied() async {
    final status = await Permission.sms.status;
    return status.isPermanentlyDenied;
  }

  // Open app settings
  Future<void> openSettings() async {
    await openAppSettings();
  }

  // Get detailed permission status
  Future<PermissionStatus> getPermissionStatus() async {
    return await Permission.sms.status;
  }

  // Check if we can request permission
  Future<bool> canRequestPermission() async {
    final status = await Permission.sms.status;
    return !status.isPermanentlyDenied;
  }

  // Request with rationale
  Future<Map<String, dynamic>> requestWithRationale() async {
    final status = await Permission.sms.status;

    if (status.isGranted) {
      return {
        'granted': true,
        'shouldShowRationale': false,
        'permanentlyDenied': false,
      };
    }

    if (status.isPermanentlyDenied) {
      return {
        'granted': false,
        'shouldShowRationale': false,
        'permanentlyDenied': true,
        'message': 'SMS permission is permanently denied. Please enable it in settings.',
      };
    }

    final newStatus = await Permission.sms.request();

    return {
      'granted': newStatus.isGranted,
      'shouldShowRationale': !newStatus.isGranted && !newStatus.isPermanentlyDenied,
      'permanentlyDenied': newStatus.isPermanentlyDenied,
      'message': newStatus.isGranted
          ? 'Permission granted successfully'
          : newStatus.isPermanentlyDenied
              ? 'Permission permanently denied. Please enable in settings.'
              : 'Permission denied. SMS parsing will not be available.',
    };
  }
}
