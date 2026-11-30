import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/api_constants.dart';

class ApiClient {
  static ApiClient? _instance;
  late final Dio dio;

  ApiClient._() {
    dio = Dio(BaseOptions(
      baseUrl: ApiConstants.baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ));

    dio.interceptors.add(_AuthInterceptor());
    dio.interceptors.add(_ErrorInterceptor());
  }

  static ApiClient get instance {
    _instance ??= ApiClient._();
    return _instance!;
  }
}

class _AuthInterceptor extends Interceptor {
  @override
  void onRequest(
      RequestOptions options, RequestInterceptorHandler handler) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');

    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    handler.next(options);
  }
}

class _ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401) {
      // Token expired or invalid — clear stored auth
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('auth_token');
      await prefs.remove('user_id');
    }

    handler.next(err);
  }
}

/// Extract a user-friendly error message from a DioException.
String getErrorMessage(DioException e) {
  if (e.response?.data is Map) {
    final data = e.response!.data as Map;
    // API may return "message", "Message", "title", or "errors"
    if (data.containsKey('message')) return data['message'].toString();
    if (data.containsKey('Message')) return data['Message'].toString();
    if (data.containsKey('title')) return data['title'].toString();
  }

  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
      return 'Connection timed out. Please check your internet connection.';
    case DioExceptionType.connectionError:
      return 'Could not connect to server. Please check your internet connection.';
    case DioExceptionType.badResponse:
      final code = e.response?.statusCode;
      if (code == 401) return 'Invalid credentials or session expired.';
      if (code == 403) return 'You do not have permission to perform this action.';
      if (code == 404) return 'The requested resource was not found.';
      if (code == 409) return 'A conflict occurred. The resource may already exist.';
      return 'Server error ($code). Please try again later.';
    default:
      return 'An unexpected error occurred. Please try again.';
  }
}
