import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import '../models/credit_score.dart';
import '../models/credit_score_factor.dart';
import '../models/credit_score_insights.dart';
import '../models/ml_cross_check.dart';
import 'api_client.dart';

class CreditScoreApiService {
  final Dio _dio = ApiClient.instance.dio;

  /// Calculate a credit score for the logged-in user
  Future<CreditScore> calculate() async {
    try {
      final response = await _dio.post(ApiConstants.creditScoreCalculate);
      return CreditScore.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }

  /// Get the current active credit score for a user
  Future<CreditScore> getCurrent(int userId) async {
    try {
      final response = await _dio.get(ApiConstants.creditScore(userId));
      return CreditScore.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }

  /// Get all historical credit scores for a user
  Future<List<CreditScore>> getHistory(int userId) async {
    try {
      final response = await _dio.get(ApiConstants.creditScoreHistory(userId));
      return (response.data as List)
          .map((json) => CreditScore.fromJson(json))
          .toList();
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }

  /// Get score breakdown factors for the current active score
  Future<List<CreditScoreFactor>> getFactors(int userId) async {
    try {
      final response = await _dio.get(ApiConstants.creditScoreFactors(userId));
      return (response.data as List)
          .map((json) => CreditScoreFactor.fromJson(json))
          .toList();
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }

  /// Compare the rule-based score with the ML model's prediction
  Future<MlCrossCheck> getMlCrossCheck(int userId) async {
    try {
      final response = await _dio.get(ApiConstants.creditScoreMlCrossCheck(userId));
      return MlCrossCheck.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }

  /// Get credit score insights with percentile and tips
  Future<CreditScoreInsights> getInsights(int userId) async {
    try {
      final response = await _dio.get(ApiConstants.creditScoreInsights(userId));
      return CreditScoreInsights.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }

  /// Download PDF credit report (returns raw bytes)
  Future<List<int>> downloadReport(int userId) async {
    try {
      final response = await _dio.get(
        ApiConstants.creditScoreReport(userId),
        options: Options(responseType: ResponseType.bytes),
      );
      return response.data;
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }
}
