import 'package:local_auth/local_auth.dart';
import 'package:local_auth/error_codes.dart' as auth_error;

class BiometricService {
  final LocalAuthentication _localAuth = LocalAuthentication();

  // Check if biometric authentication is available on device
  Future<bool> isBiometricAvailable() async {
    try {
      return await _localAuth.canCheckBiometrics;
    } catch (e) {
      return false;
    }
  }

  // Check if device has biometrics enrolled
  Future<bool> hasBiometricsEnrolled() async {
    try {
      final isAvailable = await _localAuth.canCheckBiometrics;
      if (!isAvailable) return false;

      final availableBiometrics = await _localAuth.getAvailableBiometrics();
      return availableBiometrics.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  // Get list of available biometric types
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _localAuth.getAvailableBiometrics();
    } catch (e) {
      return [];
    }
  }

  // Authenticate with biometrics
  Future<bool> authenticate({
    String localizedReason = 'Please authenticate to access your account',
    bool useErrorDialogs = true,
    bool stickyAuth = true,
  }) async {
    try {
      final isAvailable = await isBiometricAvailable();
      if (!isAvailable) {
        return false;
      }

      return await _localAuth.authenticate(
        localizedReason: localizedReason,
        options: AuthenticationOptions(
          useErrorDialogs: useErrorDialogs,
          stickyAuth: stickyAuth,
          biometricOnly: true,
        ),
      );
    } on Exception catch (e) {
      // Handle specific error cases
      if (e.toString().contains(auth_error.notAvailable)) {
        // Biometric not available
        return false;
      } else if (e.toString().contains(auth_error.notEnrolled)) {
        // No biometrics enrolled
        return false;
      } else if (e.toString().contains(auth_error.lockedOut) ||
          e.toString().contains(auth_error.permanentlyLockedOut)) {
        // Too many failed attempts
        return false;
      }
      return false;
    }
  }

  // Cancel any in-progress authentication
  Future<bool> stopAuthentication() async {
    try {
      return await _localAuth.stopAuthentication();
    } catch (e) {
      return false;
    }
  }

  // Check if device is enrolled for biometrics and prompt setup if not
  Future<BiometricStatus> checkBiometricStatus() async {
    final isAvailable = await isBiometricAvailable();
    if (!isAvailable) {
      return BiometricStatus.notAvailable;
    }

    final isEnrolled = await hasBiometricsEnrolled();
    if (!isEnrolled) {
      return BiometricStatus.notEnrolled;
    }

    return BiometricStatus.available;
  }
}

enum BiometricStatus {
  available,
  notAvailable,
  notEnrolled,
}
