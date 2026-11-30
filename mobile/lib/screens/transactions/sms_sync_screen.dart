import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/colors.dart';
import '../../services/sms_permission_service.dart';
import '../../services/sms_reader_service.dart';
import '../../services/sms_sync_tracker.dart';
import '../../providers/auth_provider.dart';
import '../../providers/transaction_provider.dart';

/// Screen for syncing past SMS messages by date range
class SmsSyncScreen extends StatefulWidget {
  const SmsSyncScreen({super.key});

  @override
  State<SmsSyncScreen> createState() => _SmsSyncScreenState();
}

class _SmsSyncScreenState extends State<SmsSyncScreen> {
  final SmsPermissionService _smsPermission = SmsPermissionService();
  final SmsReaderService _smsReader = SmsReaderService();

  DateTime? _startDate;
  DateTime? _endDate;
  bool _isLoading = false;
  bool _isCounting = false;
  // New messages not yet imported
  int _messageCount = 0;
  // All messages in range (including already imported)
  int _totalMessageCount = 0;
  Map<SmsProvider, int> _providerCounts = {};
  // Cached full SMS list for the current date range (used by sync)
  List<Map<String, dynamic>> _cachedMessages = [];
  List<SmsProvider> _enabledProviders = [];
  String? _errorMessage;
  String? _successMessage;

  @override
  void initState() {
    super.initState();
    // Default to last 30 days
    _endDate = DateTime.now();
    _startDate = _endDate!.subtract(const Duration(days: 30));

    // Schedule permission check and count after build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadEnabledProviders();
    });
  }

  Future<void> _loadEnabledProviders() async {
    final prefs = await SharedPreferences.getInstance();
    final enabledAccountIds = prefs.getStringList('enabled_accounts') ?? ['ecocash'];

    _enabledProviders = enabledAccountIds
        .map((id) => _getProviderForAccountId(id))
        .whereType<SmsProvider>()
        .toList();

    if (_enabledProviders.isEmpty) {
      _enabledProviders = [SmsProvider.ecocash];
    }

    _checkPermissionAndCount();
  }

  SmsProvider? _getProviderForAccountId(String accountId) {
    switch (accountId) {
      case 'ecocash':
        return SmsProvider.ecocash;
      case 'cabs':
        return SmsProvider.cabs;
      case 'onemoney':
        return SmsProvider.onemoney;
      case 'innbucks':
        return SmsProvider.innbucks;
      case 'telecash':
        return SmsProvider.telecash;
      default:
        return null;
    }
  }

  String _getProviderDisplayName(SmsProvider provider) {
    switch (provider) {
      case SmsProvider.ecocash:
        return 'EcoCash';
      case SmsProvider.cabs:
        return 'CABS Bank';
      case SmsProvider.onemoney:
        return 'OneMoney';
      case SmsProvider.innbucks:
        return 'InnBucks';
      case SmsProvider.telecash:
        return 'Telecash';
    }
  }

  Future<void> _checkPermissionAndCount() async {
    final hasPermission = await _smsPermission.hasPermission();
    if (hasPermission) {
      _countMessages();
    }
  }

  Future<void> _countMessages() async {
    if (_startDate == null || _endDate == null) return;

    setState(() {
      _isCounting = true;
      _errorMessage = null;
    });

    try {
      // Read ALL SMS messages in range
      final allMessages = await _smsReader.readSmsInDateRange(
        startDate: _startDate!,
        endDate: _endDate!,
        providers: _enabledProviders,
      );

      // Filter out already-imported messages using the persistent tracker
      final tracker = SmsSyncTracker.instance;
      final newMessages = await tracker.filterNew(allMessages);

      // Build per-provider counts from the new messages only
      final providerCounts = <SmsProvider, int>{};
      for (final sms in newMessages) {
        final providerName = sms['provider'] as String? ?? '';
        final provider = SmsProvider.values.firstWhere(
          (p) => p.name == providerName,
          orElse: () => SmsProvider.ecocash,
        );
        providerCounts[provider] = (providerCounts[provider] ?? 0) + 1;
      }

      setState(() {
        _cachedMessages = allMessages;
        _totalMessageCount = allMessages.length;
        _messageCount = newMessages.length;
        _providerCounts = providerCounts;
        _isCounting = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to count messages: $e';
        _isCounting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sync Past Transactions'),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Info Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.infoBlue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.infoBlue.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: AppColors.infoBlue, size: 28),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sync Transactions',
                          style: TextStyle(
                            color: AppColors.infoBlue,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Select a date range to import transactions from your enabled accounts.',
                          style: TextStyle(
                            color: AppColors.infoBlue,
                            fontSize: 13,
                          ),
                        ),
                        if (_enabledProviders.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: _enabledProviders.map((provider) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.infoBlue.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  _getProviderDisplayName(provider),
                                  style: TextStyle(
                                    color: AppColors.infoBlue,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Date Range Section
            Text(
              'Select Date Range',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),

            const SizedBox(height: 16),

            // Start Date
            InkWell(
              onTap: () => _selectStartDate(context),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.grey[50],
                ),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today, color: AppColors.primaryBlue),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Start Date',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _startDate != null
                                ? DateFormat('EEEE, MMMM d, yyyy')
                                    .format(_startDate!)
                                : 'Select start date',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.arrow_forward_ios,
                        size: 16, color: Colors.grey[400]),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // End Date
            InkWell(
              onTap: () => _selectEndDate(context),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.grey[50],
                ),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today, color: AppColors.primaryBlue),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'End Date',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _endDate != null
                                ? DateFormat('EEEE, MMMM d, yyyy')
                                    .format(_endDate!)
                                : 'Select end date',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.arrow_forward_ios,
                        size: 16, color: Colors.grey[400]),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Quick Select Buttons
            Text(
              'Quick Select',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),

            const SizedBox(height: 12),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildQuickSelectChip('Last 7 Days', 7),
                _buildQuickSelectChip('Last 30 Days', 30),
                _buildQuickSelectChip('Last 3 Months', 90),
                _buildQuickSelectChip('Last 6 Months', 180),
                _buildQuickSelectChip('Last Year', 365),
              ],
            ),

            const SizedBox(height: 32),

            // Message Count
            if (_isCounting)
              Center(
                child: Column(
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 12),
                    Text(
                      'Counting messages...',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
              )
            else if (_messageCount > 0 || _totalMessageCount > 0)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _messageCount > 0
                      ? AppColors.successGreen.withValues(alpha: 0.1)
                      : AppColors.warningOrange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _messageCount > 0
                        ? AppColors.successGreen.withValues(alpha: 0.3)
                        : AppColors.warningOrange.withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _messageCount > 0
                              ? Icons.check_circle
                              : Icons.check_circle_outline,
                          color: _messageCount > 0
                              ? AppColors.successGreen
                              : AppColors.warningOrange,
                          size: 28,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            _messageCount > 0
                                ? '$_messageCount new message${_messageCount == 1 ? '' : 's'} ready to import'
                                : 'All messages in range already imported',
                            style: TextStyle(
                              color: _messageCount > 0
                                  ? AppColors.successGreen
                                  : AppColors.warningOrange,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_providerCounts.isNotEmpty && _messageCount > 0) ...[
                      const SizedBox(height: 12),
                      ..._providerCounts.entries
                          .where((e) => e.value > 0)
                          .map((entry) => Padding(
                                padding: const EdgeInsets.only(left: 44, bottom: 4),
                                child: Text(
                                  '${_getProviderDisplayName(entry.key)}: ${entry.value} new message${entry.value == 1 ? '' : 's'}',
                                  style: TextStyle(
                                    color: AppColors.successGreen,
                                    fontSize: 13,
                                  ),
                                ),
                              )),
                    ],
                    // Show already-imported count as a subtle note
                    if (_totalMessageCount > _messageCount) ...[
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.only(left: 44),
                        child: Text(
                          '${_totalMessageCount - _messageCount} already imported',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              )
            else if (_startDate != null && _endDate != null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.warningOrange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.warningOrange.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber,
                        color: AppColors.warningOrange, size: 28),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        'No messages found in selected range',
                        style: TextStyle(
                          color: AppColors.warningOrange,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 24),

            // Error Message
            if (_errorMessage != null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red[200]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: Colors.red[700]),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(
                          color: Colors.red[700],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            if (_errorMessage != null) const SizedBox(height: 16),

            // Success Message
            if (_successMessage != null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green[200]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.green[700]),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _successMessage!,
                        style: TextStyle(
                          color: Colors.green[700],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            if (_successMessage != null) const SizedBox(height: 16),

            // Sync Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: (_isLoading || _messageCount == 0)
                    ? null
                    : _syncTransactions,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.sync, size: 24),
                          const SizedBox(width: 12),
                          Text(
                            'Sync $_messageCount Transaction${_messageCount == 1 ? '' : 's'}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
              ),
            ),

            const SizedBox(height: 24),

            // Privacy Note
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lock_outline, color: Colors.grey[600], size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Your SMS messages are processed locally on your device. Only transaction data is extracted and saved.',
                      style: TextStyle(
                        color: Colors.grey[700],
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickSelectChip(String label, int days) {
    return ChoiceChip(
      label: Text(label),
      selected: false,
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _endDate = DateTime.now();
            _startDate = _endDate!.subtract(Duration(days: days));
          });
          _countMessages();
        }
      },
      selectedColor: AppColors.primaryBlue,
      labelStyle: TextStyle(
        color: AppColors.primaryBlue,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Future<void> _selectStartDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now().subtract(const Duration(days: 30)),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primaryBlue,
              onPrimary: Colors.white,
              onSurface: AppColors.textDark,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _startDate = picked;
      });
      _countMessages();
    }
  }

  Future<void> _selectEndDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? DateTime.now(),
      firstDate: _startDate ?? DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primaryBlue,
              onPrimary: Colors.white,
              onSurface: AppColors.textDark,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _endDate = picked;
      });
      _countMessages();
    }
  }

  Future<void> _syncTransactions() async {
    if (_startDate == null || _endDate == null) {
      setState(() {
        _errorMessage = 'Please select both start and end dates';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      // Check permission
      final hasPermission = await _smsPermission.hasPermission();
      if (!hasPermission) {
        final result = await _smsPermission.requestWithRationale();
        if (result['granted'] != true) {
          setState(() {
            _errorMessage = 'SMS permission is required to sync transactions';
            _isLoading = false;
          });
          return;
        }
      }

      // Use cached messages if available, otherwise re-read
      final smsMessages = _cachedMessages.isNotEmpty
          ? _cachedMessages
          : await _smsReader.readSmsInDateRange(
              startDate: _startDate!,
              endDate: _endDate!,
              providers: _enabledProviders,
            );

      if (smsMessages.isEmpty) {
        setState(() {
          _errorMessage = 'No messages found in selected range';
          _isLoading = false;
        });
        return;
      }

      // Get user ID
      if (!mounted) return;
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.currentUser?.id;

      if (userId == null) {
        setState(() {
          _errorMessage = 'User not logged in';
          _isLoading = false;
        });
        return;
      }

      // Parse and bulk-import; provider handles tracker filtering internally
      if (!mounted) return;
      final transactionProvider =
          Provider.of<TransactionProvider>(context, listen: false);

      final importedCount =
          await transactionProvider.parseSmsMessages(userId, smsMessages);

      if (!mounted) return;

      // Re-count so the button reflects the new state (should be 0 now)
      setState(() {
        _messageCount = 0;
        _totalMessageCount = smsMessages.length;
        _providerCounts = {};
        _successMessage =
            'Imported $importedCount new transaction${importedCount == 1 ? '' : 's'}!';
        _isLoading = false;
      });

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: AppColors.successGreen, size: 32),
              SizedBox(width: 12),
              Text('Sync Complete'),
            ],
          ),
          content: Text(
            importedCount > 0
                ? 'Successfully imported $importedCount new transaction${importedCount == 1 ? '' : 's'} from your SMS messages.'
                : 'All messages in this range were already imported.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Stay Here'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);  // Close dialog
                Navigator.pop(context); // Close sync screen
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
              ),
              child: const Text('Done'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Failed to sync transactions: $e';
        _isLoading = false;
      });
    }
  }
}
