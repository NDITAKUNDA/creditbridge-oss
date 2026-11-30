import '../models/user.dart';

/// Legacy simulated auth service — replaced by AuthApiService.
/// Kept for reference; not used in production code paths.
class AuthService {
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
    await Future.delayed(const Duration(seconds: 2));

    final nameParts = fullName.trim().split(RegExp(r'\s+'));
    final firstName = nameParts.first;
    final lastName = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';

    final user = User(
      id: 0,
      roleId: 0,
      firstName: firstName,
      lastName: lastName,
      userName: phoneNumber,
      phone: phoneNumber,
      dateOfBirth: dateOfBirth,
      province: province,
      district: district,
      occupationCategory: int.tryParse(occupationCategory) ?? 0,
      primaryMobilePlatform: int.tryParse(primaryMobileMoneyPlatform) ?? 0,
      yearsUsing: int.tryParse(yearsUsingMobileMoney) ?? 0,
      createdDate: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    return {
      'success': true,
      'user': user,
      'token': 'simulated_jwt_token_${user.id}',
      'message': 'Registration successful',
    };
  }

  Future<Map<String, dynamic>> login(
      String phoneNumber, String password) async {
    await Future.delayed(const Duration(seconds: 1));

    final user = User(
      id: 0,
      roleId: 0,
      firstName: 'Demo',
      lastName: 'User',
      userName: phoneNumber,
      phone: phoneNumber,
      dateOfBirth: DateTime(1990, 1, 1),
      province: 'Harare',
      district: 'Harare',
      occupationCategory: 0,
      primaryMobilePlatform: 0,
      yearsUsing: 3,
      createdDate: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    return {
      'success': true,
      'user': user,
      'token': 'simulated_jwt_token_${user.id}',
      'message': 'Login successful',
    };
  }

  Future<Map<String, dynamic>> verifyOTP(
      String phoneNumber, String otp) async {
    await Future.delayed(const Duration(seconds: 1));

    if (otp.length == 6) {
      return {
        'success': true,
        'message': 'OTP verified successfully',
      };
    }

    return {
      'success': false,
      'message': 'Invalid OTP',
    };
  }
}
