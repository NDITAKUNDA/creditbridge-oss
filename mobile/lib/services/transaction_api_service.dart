import 'package:dio/dio.dart';
import '../core/constants/api_constants.dart';
import '../models/transaction.dart';
import '../models/transaction_statistics.dart';
import '../models/paged_response.dart';
import 'api_client.dart';

class TransactionApiService {
  final Dio _dio = ApiClient.instance.dio;

  /// Get paginated transactions
  Future<PagedResponse<Transaction>> getAll({
    int page = 1,
    int pageSize = 20,
    String? searchValue,
    String? sortColumn,
    String? sortDirection,
  }) async {
    try {
      final queryParams = <String, dynamic>{
        'page': page,
        'pageSize': pageSize,
      };
      if (searchValue != null && searchValue.isNotEmpty) {
        queryParams['searchValue'] = searchValue;
      }
      if (sortColumn != null) queryParams['sortColumn'] = sortColumn;
      if (sortDirection != null) queryParams['sortDirection'] = sortDirection;

      final response = await _dio.get(
        ApiConstants.transactions,
        queryParameters: queryParams,
      );
      return PagedResponse.fromJson(response.data, Transaction.fromJson);
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }

  /// Get a single transaction by ID
  Future<Transaction> getDetail(int id) async {
    try {
      final response = await _dio.get('${ApiConstants.transactionDetail}/$id');
      return Transaction.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }

  /// Create a single transaction
  Future<Transaction> create({
    required int providerId,
    required double amount,
    required int currencyId,
    required DateTime date,
    String? receiverName,
    String? receiverPhone,
    String? referenceNumber,
    String? accountNumber,
    double balance = 0.0,
    int type = 0,
    int category = 0,
    int direction = 0,
    bool isRecurring = false,
    String? externalTransactionId,
    String? merchantName,
    String? rawMessage,
  }) async {
    try {
      final response = await _dio.post(ApiConstants.transactionCreate, data: {
        'ProviderId': providerId,
        'Amount': amount,
        'CurrencyId': currencyId,
        'Date': date.toIso8601String(),
        'ReceiverName': receiverName,
        'ReceiverPhone': receiverPhone,
        'ReferenceNumber': referenceNumber,
        'AccountNumber': accountNumber,
        'Balance': balance,
        'Type': type,
        'Category': category,
        'MerchantCategoryCode': 0,
        'Direction': direction,
        'IsRecurring': isRecurring,
        'ExternalTransactionId': externalTransactionId,
        'MerchantName': merchantName,
        'RawMessage': rawMessage,
      });
      return Transaction.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }

  /// Bulk import transactions (up to 500)
  Future<int> bulkImport(List<Map<String, dynamic>> transactions) async {
    try {
      final response = await _dio.post(
        ApiConstants.transactionBulkImport,
        data: transactions,
      );
      return response.data['Imported'] ?? response.data['imported'] ?? 0;
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }

  /// Update a transaction
  Future<Transaction> update(Map<String, dynamic> transactionData) async {
    try {
      final response = await _dio.put(
        ApiConstants.transactionUpdate,
        data: transactionData,
      );
      return Transaction.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }

  /// Delete a transaction
  Future<void> delete(int id) async {
    try {
      await _dio.delete('${ApiConstants.transactionDelete}/$id');
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }

  /// Get transaction statistics for a user
  Future<TransactionStatistics> getStatistics(int userId, {int months = 6}) async {
    try {
      final response = await _dio.get(
        '${ApiConstants.transactionStatistics}/$userId',
        queryParameters: {'months': months},
      );
      return TransactionStatistics.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }

  /// Get categorized transactions
  Future<PagedResponse<Transaction>> getCategorized({
    int page = 1,
    int pageSize = 20,
    String? searchValue,
  }) async {
    try {
      final queryParams = <String, dynamic>{
        'page': page,
        'pageSize': pageSize,
      };
      if (searchValue != null && searchValue.isNotEmpty) {
        queryParams['searchValue'] = searchValue;
      }

      final response = await _dio.get(
        ApiConstants.transactionCategorized,
        queryParameters: queryParams,
      );
      return PagedResponse.fromJson(response.data, Transaction.fromJson);
    } on DioException catch (e) {
      throw Exception(getErrorMessage(e));
    }
  }
}
