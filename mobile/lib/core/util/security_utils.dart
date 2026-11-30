import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';

class SecurityUtils {
  // Generate a random salt for password hashing
  static String generateSalt({int length = 32}) {
    final random = Random.secure();
    final saltBytes = List<int>.generate(length, (_) => random.nextInt(256));
    return base64Url.encode(saltBytes);
  }

  // Hash password with salt using PBKDF2-like approach
  static String hashPassword(String password, String salt) {
    // Combine password and salt
    final saltedPassword = '$password$salt';

    // Perform multiple rounds of hashing for security
    var hash = saltedPassword;
    for (int i = 0; i < 10000; i++) {
      final bytes = utf8.encode(hash);
      hash = sha256.convert(bytes).toString();
    }

    return hash;
  }

  // Verify password against stored hash
  static bool verifyPassword(String password, String salt, String storedHash) {
    final hash = hashPassword(password, salt);
    return hash == storedHash;
  }

  // Generate a secure random token
  static String generateToken({int length = 32}) {
    final random = Random.secure();
    final bytes = List<int>.generate(length, (_) => random.nextInt(256));
    return base64Url.encode(bytes);
  }

  // Hash data (generic)
  static String hashData(String data) {
    final bytes = utf8.encode(data);
    return sha256.convert(bytes).toString();
  }

  // Validate password strength
  static bool isPasswordStrong(String password) {
    if (password.length < 8) return false;

    // Must contain at least one uppercase letter
    if (!password.contains(RegExp(r'[A-Z]'))) return false;

    // Must contain at least one lowercase letter
    if (!password.contains(RegExp(r'[a-z]'))) return false;

    // Must contain at least one digit
    if (!password.contains(RegExp(r'[0-9]'))) return false;

    return true;
  }

  // Get password strength feedback
  static String getPasswordStrengthFeedback(String password) {
    if (password.isEmpty) {
      return 'Password is required';
    }

    if (password.length < 8) {
      return 'Password must be at least 8 characters long';
    }

    if (!password.contains(RegExp(r'[A-Z]'))) {
      return 'Password must contain at least one uppercase letter';
    }

    if (!password.contains(RegExp(r'[a-z]'))) {
      return 'Password must contain at least one lowercase letter';
    }

    if (!password.contains(RegExp(r'[0-9]'))) {
      return 'Password must contain at least one number';
    }

    return '';
  }
}
