import 'package:uuid/uuid.dart';
import '../models/user.dart';
import '../models/audit_log.dart';
import '../core/util/security_utils.dart';
import 'database_service.dart';
import 'biometric_service.dart';

class LocalAuthService {
  final DatabaseService _db = DatabaseService();
  final BiometricService _biometric = BiometricService();

  // Register new user with local database
  Future<Map<String, dynamic>> register({
    required String fullName,
    required String nationalId,
    required String phoneNumber,
    required DateTime dateOfBirth,
    required String province,
    required String district,
    required String occupationCategory,
    required String primaryMobileMoneyPlatform,
    required String yearsUsingMobileMoney,
    required String password,
  }) async {
    try {
      // Check if user already exists with this phone number or national ID
      final existingUsers = await _db.query(
        'users',
        where: 'phone_number = ? OR national_id = ?',
        whereArgs: [phoneNumber, nationalId],
      );

      if (existingUsers.isNotEmpty) {
        return {
          'success': false,
          'message': 'User with this phone number or national ID already exists',
        };
      }

      // Validate password strength
      if (!SecurityUtils.isPasswordStrong(password)) {
        return {
          'success': false,
          'message': SecurityUtils.getPasswordStrengthFeedback(password),
        };
      }

      // Generate salt and hash password
      final salt = SecurityUtils.generateSalt();
      final passwordHash = SecurityUtils.hashPassword(password, salt);

      // Create user object
      final now = DateTime.now();
      final userId = const Uuid().v4();

      // Parse string values to ints for the new User model
      final occCategory = int.tryParse(occupationCategory) ?? 0;
      final mobilePlatform = int.tryParse(primaryMobileMoneyPlatform) ?? 0;
      final yearsUsingInt = int.tryParse(yearsUsingMobileMoney) ?? 0;

      // Split fullName into first and last name
      final nameParts = fullName.trim().split(RegExp(r'\s+'));
      final firstName = nameParts.first;
      final lastName = nameParts.length > 1
          ? nameParts.sublist(1).join(' ')
          : '';

      final user = User(
        id: 0, // Local placeholder; real ID assigned by backend
        roleId: 0, // Default role; assigned by backend
        firstName: firstName,
        lastName: lastName,
        userName: phoneNumber, // Use phone number as username for local auth
        phone: phoneNumber,
        dateOfBirth: dateOfBirth,
        province: province,
        district: district,
        occupationCategory: occCategory,
        primaryMobilePlatform: mobilePlatform,
        yearsUsing: yearsUsingInt,
        biometricEnabled: false,
        createdDate: now,
        updatedAt: now,
      );

      // Insert user into database
      final userData = user.toJson();
      userData['password_hash'] = passwordHash;
      userData['salt'] = salt;

      await _db.insert('users', userData);

      // Log the registration
      await _logAudit(
        userId: userId,
        action: 'USER_REGISTERED',
        entityType: 'users',
        entityId: userId,
        status: 'success',
      );

      // Generate session token
      final token = SecurityUtils.generateToken();

      return {
        'success': true,
        'user': user,
        'token': token,
        'message': 'Registration successful',
      };
    } catch (e) {
      await _logAudit(
        action: 'USER_REGISTRATION_FAILED',
        status: 'error',
        errorMessage: e.toString(),
      );

      return {
        'success': false,
        'message': 'Registration failed. Please try again.',
      };
    }
  }

  // Login with phone number and password
  Future<Map<String, dynamic>> login(String phoneNumber, String password) async {
    try {
      // Find user by phone number
      final users = await _db.query(
        'users',
        where: 'phone_number = ?',
        whereArgs: [phoneNumber],
      );

      if (users.isEmpty) {
        await _logAudit(
          action: 'LOGIN_FAILED',
          status: 'error',
          errorMessage: 'User not found',
        );

        return {
          'success': false,
          'message': 'Invalid phone number or password',
        };
      }

      final userData = users.first;
      final storedHash = userData['password_hash'] as String;
      final salt = userData['salt'] as String;

      // Verify password
      final isValid = SecurityUtils.verifyPassword(password, salt, storedHash);

      if (!isValid) {
        await _logAudit(
          userId: userData['id']?.toString(),
          action: 'LOGIN_FAILED',
          status: 'error',
          errorMessage: 'Invalid password',
        );

        return {
          'success': false,
          'message': 'Invalid phone number or password',
        };
      }

      // Update last login timestamp
      await _db.update(
        'users',
        {'last_login_at': DateTime.now().toIso8601String()},
        where: 'id = ?',
        whereArgs: [userData['id']],
      );

      // Create user object
      final user = User.fromJson(userData);

      // Log successful login
      await _logAudit(
        userId: user.id.toString(),
        action: 'USER_LOGIN',
        entityType: 'users',
        entityId: user.id.toString(),
        status: 'success',
      );

      // Generate session token
      final token = SecurityUtils.generateToken();

      return {
        'success': true,
        'user': user,
        'token': token,
        'message': 'Login successful',
      };
    } catch (e) {
      await _logAudit(
        action: 'LOGIN_ERROR',
        status: 'error',
        errorMessage: e.toString(),
      );

      return {
        'success': false,
        'message': 'Login failed. Please try again.',
      };
    }
  }

  // Login with biometric authentication
  Future<Map<String, dynamic>> loginWithBiometric(String phoneNumber) async {
    try {
      // Find user by phone number
      final users = await _db.query(
        'users',
        where: 'phone_number = ?',
        whereArgs: [phoneNumber],
      );

      if (users.isEmpty) {
        return {
          'success': false,
          'message': 'User not found',
        };
      }

      final userData = users.first;

      // Check if biometric is enabled for this user
      if (userData['biometric_enabled'] != 1) {
        return {
          'success': false,
          'message': 'Biometric authentication is not enabled for this account',
        };
      }

      // Authenticate with biometric
      final authenticated = await _biometric.authenticate(
        localizedReason: 'Authenticate to login to CreditBridge',
      );

      if (!authenticated) {
        await _logAudit(
          userId: userData['id']?.toString(),
          action: 'BIOMETRIC_LOGIN_FAILED',
          status: 'error',
          errorMessage: 'Biometric authentication failed',
        );

        return {
          'success': false,
          'message': 'Biometric authentication failed',
        };
      }

      // Update last login timestamp
      await _db.update(
        'users',
        {'last_login_at': DateTime.now().toIso8601String()},
        where: 'id = ?',
        whereArgs: [userData['id']],
      );

      // Create user object
      final user = User.fromJson(userData);

      // Log successful login
      await _logAudit(
        userId: user.id.toString(),
        action: 'BIOMETRIC_LOGIN',
        entityType: 'users',
        entityId: user.id.toString(),
        status: 'success',
      );

      // Generate session token
      final token = SecurityUtils.generateToken();

      return {
        'success': true,
        'user': user,
        'token': token,
        'message': 'Login successful',
      };
    } catch (e) {
      await _logAudit(
        action: 'BIOMETRIC_LOGIN_ERROR',
        status: 'error',
        errorMessage: e.toString(),
      );

      return {
        'success': false,
        'message': 'Biometric login failed. Please try again.',
      };
    }
  }

  // Enable biometric authentication for user
  Future<Map<String, dynamic>> enableBiometric(String userId) async {
    try {
      // Check if biometric is available
      final biometricStatus = await _biometric.checkBiometricStatus();

      if (biometricStatus == BiometricStatus.notAvailable) {
        return {
          'success': false,
          'message': 'Biometric authentication is not available on this device',
        };
      }

      if (biometricStatus == BiometricStatus.notEnrolled) {
        return {
          'success': false,
          'message': 'Please enroll biometric credentials in your device settings first',
        };
      }

      // Authenticate to confirm user's identity
      final authenticated = await _biometric.authenticate(
        localizedReason: 'Authenticate to enable biometric login',
      );

      if (!authenticated) {
        return {
          'success': false,
          'message': 'Biometric authentication failed',
        };
      }

      // Enable biometric for user
      await _db.update(
        'users',
        {
          'biometric_enabled': 1,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [userId],
      );

      await _logAudit(
        userId: userId,
        action: 'BIOMETRIC_ENABLED',
        entityType: 'users',
        entityId: userId,
        status: 'success',
      );

      return {
        'success': true,
        'message': 'Biometric authentication enabled',
      };
    } catch (e) {
      await _logAudit(
        userId: userId,
        action: 'BIOMETRIC_ENABLE_ERROR',
        status: 'error',
        errorMessage: e.toString(),
      );

      return {
        'success': false,
        'message': 'Failed to enable biometric authentication',
      };
    }
  }

  // Disable biometric authentication for user
  Future<Map<String, dynamic>> disableBiometric(String userId) async {
    try {
      await _db.update(
        'users',
        {
          'biometric_enabled': 0,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [userId],
      );

      await _logAudit(
        userId: userId,
        action: 'BIOMETRIC_DISABLED',
        entityType: 'users',
        entityId: userId,
        status: 'success',
      );

      return {
        'success': true,
        'message': 'Biometric authentication disabled',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Failed to disable biometric authentication',
      };
    }
  }

  // Get user by ID
  Future<User?> getUserById(String userId) async {
    try {
      final users = await _db.query(
        'users',
        where: 'id = ?',
        whereArgs: [userId],
      );

      if (users.isEmpty) return null;

      return User.fromJson(users.first);
    } catch (e) {
      return null;
    }
  }

  // Get user by phone number
  Future<User?> getUserByPhone(String phoneNumber) async {
    try {
      final users = await _db.query(
        'users',
        where: 'phone_number = ?',
        whereArgs: [phoneNumber],
      );

      if (users.isEmpty) return null;

      return User.fromJson(users.first);
    } catch (e) {
      return null;
    }
  }

  // Change password
  Future<Map<String, dynamic>> changePassword({
    required String userId,
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      // Get user
      final users = await _db.query(
        'users',
        where: 'id = ?',
        whereArgs: [userId],
      );

      if (users.isEmpty) {
        return {
          'success': false,
          'message': 'User not found',
        };
      }

      final userData = users.first;
      final storedHash = userData['password_hash'] as String;
      final salt = userData['salt'] as String;

      // Verify old password
      final isValid = SecurityUtils.verifyPassword(oldPassword, salt, storedHash);

      if (!isValid) {
        await _logAudit(
          userId: userId,
          action: 'PASSWORD_CHANGE_FAILED',
          status: 'error',
          errorMessage: 'Invalid old password',
        );

        return {
          'success': false,
          'message': 'Invalid old password',
        };
      }

      // Validate new password strength
      if (!SecurityUtils.isPasswordStrong(newPassword)) {
        return {
          'success': false,
          'message': SecurityUtils.getPasswordStrengthFeedback(newPassword),
        };
      }

      // Generate new salt and hash
      final newSalt = SecurityUtils.generateSalt();
      final newPasswordHash = SecurityUtils.hashPassword(newPassword, newSalt);

      // Update password
      await _db.update(
        'users',
        {
          'password_hash': newPasswordHash,
          'salt': newSalt,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [userId],
      );

      await _logAudit(
        userId: userId,
        action: 'PASSWORD_CHANGED',
        entityType: 'users',
        entityId: userId,
        status: 'success',
      );

      return {
        'success': true,
        'message': 'Password changed successfully',
      };
    } catch (e) {
      await _logAudit(
        userId: userId,
        action: 'PASSWORD_CHANGE_ERROR',
        status: 'error',
        errorMessage: e.toString(),
      );

      return {
        'success': false,
        'message': 'Failed to change password',
      };
    }
  }

  // Helper method to log audit events
  Future<void> _logAudit({
    String? userId,
    required String action,
    String? entityType,
    String? entityId,
    String? status,
    String? errorMessage,
  }) async {
    try {
      final auditLog = AuditLog(
        id: const Uuid().v4(),
        userId: userId,
        action: action,
        entityType: entityType,
        entityId: entityId,
        status: status,
        errorMessage: errorMessage,
        createdAt: DateTime.now(),
      );

      await _db.insert('audit_logs', auditLog.toJson());
    } catch (e) {
      // Silently fail - don't throw errors for audit logging
    }
  }

  // Check if biometric is available on device
  Future<bool> isBiometricAvailable() async {
    return await _biometric.isBiometricAvailable();
  }

  // Check biometric status
  Future<BiometricStatus> checkBiometricStatus() async {
    return await _biometric.checkBiometricStatus();
  }
}
