import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import '../models/user.dart';
import 'api_client.dart';

class UserApiService {
  final Dio dio = ApiClient.instance.dio;

  Future<String> uploadProfileImage({
    required int userId,
    required String filePath,
    required String mimeType,
  }) async {
    try {
      final ext = filePath.split('.').last.toLowerCase();
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          filePath,
          filename: 'profile.$ext',
          contentType: DioMediaType.parse(mimeType),
        ),
      });

      final response = await dio.post(
        ApiConstants.userProfileImage(userId),
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );

      return (response.data['path'] as String?) ?? '';
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }

  Future<String> uploadIdDocument({
    required int userId,
    required String filePath,
    required String mimeType,
  }) async {
    try {
      final ext = filePath.split('.').last.toLowerCase();
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          filePath,
          filename: 'id_document.$ext',
          contentType: DioMediaType.parse(mimeType),
        ),
      });

      final response = await dio.post(
        ApiConstants.userIdDocument(userId),
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );

      return (response.data['path'] as String?) ?? '';
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }

  Future<Uint8List?> getProfileImageBytes(int userId) async {
    try {
      final response = await dio.get(
        ApiConstants.userProfileImage(userId),
        options: Options(responseType: ResponseType.bytes),
      );
      if (response.statusCode == 200 && response.data != null) {
        return Uint8List.fromList(response.data as List<int>);
      }
      return null;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw Exception(getErrorMessage(e));
    }
  }

  Future<User> getMyProfile() async {
    try {
      final response = await dio.get(ApiConstants.userMe);
      return User.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }
}
