import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import '../models/user.dart';
import '../models/user_session.dart';
import 'api_client.dart';

class AuthApiService {
  final Dio _dio = ApiClient.instance.dio;

  /// Login with phone/username + password
  Future<UserSession> login(String userName, String password,
      {bool rememberMe = false}) async {
    try {
      print(
          'Attempting login for user: $userName on endpoint: ${ApiConstants.login}');
      final response = await _dio.post(ApiConstants.login, data: {
        'UserName': userName,
        'Password': password,
        'RememberMe': rememberMe,
      });
      return UserSession.fromJson(response.data);
    } on DioException catch (e) {
      print('Login error: ${e.response?.data ?? e.message}');
      throw Exception(getErrorMessage(e));
    }
  }

  /// Self-registration
  Future<User> signup({
    required String firstName,
    required String lastName,
    required String userName,
    required String password,
    required String phone,
    String? email,
    DateTime? dateOfBirth,
    String? province,
    String? district,
    int occupationCategory = 0,
    int primaryMobilePlatform = 0,
    int yearsUsing = 0,
    int roleId = 3,
  }) async {
    try {
      final response = await _dio.post(ApiConstants.signup, data: {
        'RoleId': roleId,
        'FirstName': firstName,
        'LastName': lastName,
        'UserName': userName,
        'Email': email,
        'Password': password,
        'Phone': phone,
        'DateofBirth': dateOfBirth?.toIso8601String(),
        'Province': province,
        'District': district,
        'OccupationCategory': occupationCategory,
        'PrimaryMobilePlatform': primaryMobilePlatform,
        'YearsUsing': yearsUsing,
      });
      return User.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }

  /// Get current authenticated user session info
  Future<UserSession> getCurrentUser() async {
    try {
      final response = await _dio.get(ApiConstants.currentUser);
      return UserSession.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }

  /// Get full user profile
  Future<User> getMyProfile() async {
    try {
      final response = await _dio.get(ApiConstants.userMe);
      return User.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }

  /// Logout (revoke token)
  Future<void> logout() async {
    try {
      await _dio.post(ApiConstants.logout);
    } on DioException {
      // Ignore logout errors — we clear locally regardless
    }
  }

  /// Change password
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await _dio.post(ApiConstants.changePassword, data: {
        'CurrentPassword': currentPassword,
        'NewPassword': newPassword,
      });
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }

  /// Forgot password
  Future<String> forgotPassword(String email) async {
    try {
      final response = await _dio.post(ApiConstants.forgotPassword, data: {
        'Email': email,
      });
      return response.data['message'] ?? 'Password reset initiated.';
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }

  /// Reset password with token
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    try {
      await _dio.post(ApiConstants.resetPassword, data: {
        'Token': token,
        'NewPassword': newPassword,
      });
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }
}
