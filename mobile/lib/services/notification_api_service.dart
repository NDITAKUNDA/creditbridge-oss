import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import '../models/notification.dart';
import '../models/paged_response.dart';
import 'api_client.dart';

class NotificationApiService {
  final Dio _dio = ApiClient.instance.dio;

  /// Get paginated notifications
  Future<PagedResponse<AppNotification>> getAll({
    int page = 1,
    int pageSize = 20,
    bool? unreadOnly,
  }) async {
    try {
      final queryParams = <String, dynamic>{
        'page': page,
        'pageSize': pageSize,
      };
      if (unreadOnly != null) queryParams['unreadOnly'] = unreadOnly;

      final response = await _dio.get(
        ApiConstants.notifications,
        queryParameters: queryParams,
      );
      return PagedResponse.fromJson(response.data, AppNotification.fromJson);
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }

  /// Get unread count
  Future<int> getUnreadCount() async {
    try {
      final response = await _dio.get(ApiConstants.notificationsUnreadCount);
      return response.data['UnreadCount'] ?? response.data['unreadCount'] ?? 0;
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }

  /// Mark a single notification as read
  Future<AppNotification> markAsRead(int id) async {
    try {
      final response = await _dio.put(ApiConstants.notificationRead(id));
      return AppNotification.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }

  /// Mark all notifications as read
  Future<int> markAllAsRead() async {
    try {
      final response = await _dio.put(ApiConstants.notificationsReadAll);
      return response.data['MarkedAsRead'] ?? response.data['markedAsRead'] ?? 0;
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }

  /// Delete a notification
  Future<void> delete(int id) async {
    try {
      await _dio.delete(ApiConstants.notificationDelete(id));
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }
}
