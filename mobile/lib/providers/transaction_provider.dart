import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/transaction.dart';
import '../models/transaction_statistics.dart';
import '../services/transaction_api_service.dart';
import '../services/sms_permission_service.dart';
import '../services/transaction_service.dart';
import '../services/provider_api_service.dart';
import '../services/sms_sync_tracker.dart';

/// Provider for managing transaction state and operations
class TransactionProvider extends ChangeNotifier {
  final TransactionApiService _apiService = TransactionApiService();
  final TransactionService _localService = TransactionService();
  final SmsPermissionService _smsPermission = SmsPermissionService();
  final ProviderApiService _providerService = ProviderApiService.instance;
  final SmsSyncTracker _syncTracker = SmsSyncTracker.instance;

  // State
  List<Transaction> _transactions = [];
  List<Transaction> _filteredTransactions = [];
  bool _isLoading = false;
  String? _errorMessage;
  String _searchQuery = '';

  // Filter state
  TransactionType? _filterType;
  DateTime? _filterStartDate;
  DateTime? _filterEndDate;
  String? _filterPlatform;
  TransactionStatus? _filterStatus;

  // Pagination
  int _currentPage = 1;
  final int _pageSize = 20;
  bool _hasMoreData = true;
  int _totalRecords = 0;

  // Summary data
  double _totalIncome = 0.0;
  double _totalExpenses = 0.0;
  double _balance = 0.0;
  TransactionStatistics? _statistics;

  // Getters
  List<Transaction> get transactions => _filteredTransactions.isNotEmpty || _searchQuery.isNotEmpty || hasActiveFilters
      ? _filteredTransactions
      : _transactions;
  List<Transaction> get allTransactions => _transactions;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  TransactionType? get filterType => _filterType;
  DateTime? get filterStartDate => _filterStartDate;
  DateTime? get filterEndDate => _filterEndDate;
  String? get filterPlatform => _filterPlatform;
  TransactionStatus? get filterStatus => _filterStatus;
  bool get hasMoreData => _hasMoreData;
  double get totalIncome => _totalIncome;
  double get totalExpenses => _totalExpenses;
  double get balance => _balance;
  TransactionStatistics? get statistics => _statistics;
  int get totalRecords => _totalRecords;

  bool get hasActiveFilters =>
      _filterType != null ||
      _filterStartDate != null ||
      _filterEndDate != null ||
      _filterPlatform != null ||
      _filterStatus != null;

  Map<TransactionType, double> get summaryByType {
    final map = <TransactionType, double>{};
    for (final tx in _transactions) {
      map[tx.type] = (map[tx.type] ?? 0) + tx.amount;
    }
    return map;
  }

  Map<String, double> get summaryByPlatform {
    final map = <String, double>{};
    for (final tx in _transactions) {
      final platform = tx.platform ?? 'Unknown';
      map[platform] = (map[platform] ?? 0) + tx.amount;
    }
    return map;
  }

  /// Load transactions from API (paginated)
  Future<void> loadTransactions(dynamic userId, {bool refresh = false}) async {
    if (refresh) {
      _currentPage = 1;
      _hasMoreData = true;
      _transactions.clear();
    }

    if (!_hasMoreData && !refresh) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final pagedResult = await _apiService.getAll(
        page: _currentPage,
        pageSize: _pageSize,
      );

      _totalRecords = pagedResult.totalRecords;

      if (pagedResult.data.isEmpty) {
        _hasMoreData = false;
      } else {
        _transactions.addAll(pagedResult.data);
        _hasMoreData = pagedResult.hasNextPage;
        _currentPage++;
        _calculateLocalSummaries();
        _applyFilters();
      }

      _errorMessage = null;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load transaction statistics from API
  Future<void> loadStatistics(int userId, {int months = 6}) async {
    try {
      _statistics = await _apiService.getStatistics(userId, months: months);
      if (_statistics != null) {
        _totalIncome = _statistics!.totalIncome;
        _totalExpenses = _statistics!.totalExpenses;
        _balance = _statistics!.netFlow;
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to load statistics: $e');
    }
  }

  /// Parse SMS messages locally, then bulk-import to API.
  ///
  /// Filters out messages already tracked by [SmsSyncTracker] before parsing,
  /// and marks all processed messages as imported afterwards.
  /// Returns the number of transactions actually imported.
  Future<int> parseSmsMessages(
    dynamic userId,
    List<Map<String, dynamic>> smsMessages,
  ) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final hasPermission = await _smsPermission.hasPermission();
      if (!hasPermission) {
        _errorMessage = 'SMS permission not granted';
        _isLoading = false;
        notifyListeners();
        return 0;
      }

      // Skip messages that were already imported in a previous sync
      final newMessages = await _syncTracker.filterNew(smsMessages);

      if (newMessages.isEmpty) {
        // All already imported — not an error, just nothing to do
        _isLoading = false;
        notifyListeners();
        return 0;
      }

      // Parse locally
      final parsedTransactions =
          await _localService.parseSmsMessages(newMessages);

      if (parsedTransactions.isEmpty) {
        // Mark as processed so we don't recount them next time
        await _syncTracker.markImported(smsMessages);
        _isLoading = false;
        notifyListeners();
        return 0;
      }

      // Secondary in-memory dedup against the current loaded page
      final uniqueTransactions = await _localService.removeDuplicates(
        parsedTransactions,
        _transactions,
      );

      if (uniqueTransactions.isEmpty) {
        await _syncTracker.markImported(smsMessages);
        _isLoading = false;
        notifyListeners();
        return 0;
      }

      // Resolve provider IDs from API before building payloads
      final providerMap = await _providerService.getProviderMap();

      final apiPayloads = uniqueTransactions
          .map((tx) => tx.toApiJson(
                apiProviderId: providerMap[tx.platform?.toLowerCase()],
              ))
          .toList();

      // Send in batches of 500
      int imported = 0;
      for (var i = 0; i < apiPayloads.length; i += 500) {
        final batch = apiPayloads.sublist(
          i,
          i + 500 > apiPayloads.length ? apiPayloads.length : i + 500,
        );
        imported += await _apiService.bulkImport(batch);
      }

      debugPrint('Bulk imported $imported transactions to API');

      // Mark ALL input SMS (including already-parsed ones) so they're never
      // reprocessed, and record the sync timestamp
      await _syncTracker.markImported(smsMessages);
      await _syncTracker.updateLastSyncTime(DateTime.now());

      // Refresh from API to get server-assigned IDs
      await loadTransactions(userId, refresh: true);

      _errorMessage = null;
      return imported;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return 0;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Add a manual transaction via API
  Future<void> addManualTransaction({
    required dynamic userId,
    required double amount,
    required TransactionType type,
    required DateTime date,
    String? description,
    String? platform,
    String? recipient,
    String? sender,
    String? referenceNumber,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final providerMap = await _providerService.getProviderMap();
      final resolvedProviderId = providerMap[platform?.toLowerCase()] ?? 1;

      final transaction = await _apiService.create(
        providerId: resolvedProviderId,
        amount: amount,
        currencyId: 1,
        date: date,
        receiverName: recipient,
        referenceNumber: referenceNumber,
        merchantName: description,
        type: _mapTransactionTypeToApi(type),
        direction: (type == TransactionType.received || type == TransactionType.deposit) ? 1 : (type == TransactionType.other) ? 0 : 2,
        externalTransactionId: const Uuid().v4(),
      );

      _transactions.insert(0, transaction);
      _calculateLocalSummaries();
      _applyFilters();

      _errorMessage = null;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Delete a transaction via API
  Future<void> deleteTransaction(dynamic transactionId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final id = transactionId is int ? transactionId : int.parse(transactionId.toString());
      await _apiService.delete(id);

      _transactions.removeWhere((tx) => tx.id == id);
      _calculateLocalSummaries();
      _applyFilters();

      _errorMessage = null;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // --- Filtering / Search (all local on fetched data) ---

  void searchTransactions(String query) {
    _searchQuery = query;
    _applyFilters();
    notifyListeners();
  }

  void clearSearch() {
    _searchQuery = '';
    _applyFilters();
    notifyListeners();
  }

  void setFilterType(TransactionType? type) {
    _filterType = type;
    _applyFilters();
    notifyListeners();
  }

  void setFilterDateRange(DateTime? startDate, DateTime? endDate) {
    _filterStartDate = startDate;
    _filterEndDate = endDate;
    _applyFilters();
    notifyListeners();
  }

  void setFilterPlatform(String? platform) {
    _filterPlatform = platform;
    _applyFilters();
    notifyListeners();
  }

  void setFilterStatus(TransactionStatus? status) {
    _filterStatus = status;
    _applyFilters();
    notifyListeners();
  }

  void setFilters({
    TransactionType? type,
    DateTime? startDate,
    DateTime? endDate,
    String? platform,
    TransactionStatus? status,
  }) {
    _filterType = type;
    _filterStartDate = startDate;
    _filterEndDate = endDate;
    _filterPlatform = platform;
    _filterStatus = status;
    _applyFilters();
    notifyListeners();
  }

  void clearFilters() {
    _filterType = null;
    _filterStartDate = null;
    _filterEndDate = null;
    _filterPlatform = null;
    _filterStatus = null;
    _searchQuery = '';
    _applyFilters();
    notifyListeners();
  }

  List<Transaction> getTransactionsForDateRange(
    DateTime startDate,
    DateTime endDate,
  ) {
    return _transactions.where((tx) {
      return tx.date.isAfter(startDate.subtract(const Duration(days: 1))) &&
          tx.date.isBefore(endDate.add(const Duration(days: 1)));
    }).toList();
  }

  List<Transaction> getRecentTransactions({int days = 7}) {
    final cutoffDate = DateTime.now().subtract(Duration(days: days));
    return _transactions.where((tx) => tx.date.isAfter(cutoffDate)).toList();
  }

  Transaction? getTransactionById(dynamic id) {
    final intId = id is int ? id : int.tryParse(id.toString());
    try {
      return _transactions.firstWhere((tx) => tx.id == intId);
    } catch (e) {
      return null;
    }
  }

  Future<void> refresh(dynamic userId) async {
    await loadTransactions(userId, refresh: true);
  }

  Future<void> loadMore(dynamic userId) async {
    if (!_hasMoreData || _isLoading) return;
    await loadTransactions(userId, refresh: false);
  }

  Map<String, List<Transaction>> getGroupedTransactions({
    String groupBy = 'day',
  }) {
    final txList = _filteredTransactions.isNotEmpty || _searchQuery.isNotEmpty || hasActiveFilters
        ? _filteredTransactions
        : _transactions;
    return _localService.groupTransactionsByDate(txList, groupBy: groupBy);
  }

  void _applyFilters() {
    List<Transaction> filtered = List.from(_transactions);

    if (_searchQuery.isNotEmpty) {
      filtered = _localService.searchTransactions(_searchQuery, filtered);
    }

    filtered = _localService.filterTransactions(
      transactions: filtered,
      type: _filterType,
      startDate: _filterStartDate,
      endDate: _filterEndDate,
      platform: _filterPlatform,
      status: _filterStatus,
    );

    _filteredTransactions = filtered;
  }

  void _calculateLocalSummaries() {
    _totalIncome = 0;
    _totalExpenses = 0;
    for (final tx in _transactions) {
      if (tx.isOutgoing) {
        _totalExpenses += tx.amount;
      } else {
        _totalIncome += tx.amount;
      }
    }
    _balance = _totalIncome - _totalExpenses;
  }

  void clear() {
    _transactions.clear();
    _filteredTransactions.clear();
    _currentPage = 1;
    _hasMoreData = true;
    _searchQuery = '';
    _filterType = null;
    _filterStartDate = null;
    _filterEndDate = null;
    _filterPlatform = null;
    _filterStatus = null;
    _totalIncome = 0.0;
    _totalExpenses = 0.0;
    _balance = 0.0;
    _statistics = null;
    _errorMessage = null;
    notifyListeners();
  }


  int _mapTransactionTypeToApi(TransactionType type) {
    switch (type) {
      case TransactionType.sent:        return 1; // PeerToPeer
      case TransactionType.received:    return 1; // PeerToPeer
      case TransactionType.billPayment: return 3; // BillPayment
      case TransactionType.airtime:     return 4; // Airtime
      case TransactionType.withdrawal:  return 5; // CashOut
      case TransactionType.deposit:     return 6; // CashIn
      case TransactionType.other:       return 0; // Unknown
    }
  }
}
