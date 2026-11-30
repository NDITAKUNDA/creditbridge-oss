import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/colors.dart';
import '../../models/financial_account.dart';
import '../../services/sms_reader_service.dart';
import '../../services/sms_permission_service.dart';
import '../transactions/sms_sync_screen.dart';

/// Screen for selecting financial data sources (accounts) for credit scoring
class AccountSelectionScreen extends StatefulWidget {
  const AccountSelectionScreen({super.key});

  @override
  State<AccountSelectionScreen> createState() => _AccountSelectionScreenState();
}

class _AccountSelectionScreenState extends State<AccountSelectionScreen> {
  final SmsPermissionService _smsPermission = SmsPermissionService();
  final SmsReaderService _smsReader = SmsReaderService();

  List<FinancialAccount> _accounts = [];
  final Map<String, int> _messageCounts = {};
  bool _isLoading = true;
  bool _isCounting = false;

  @override
  void initState() {
    super.initState();
    _loadAccounts();
  }

  Future<void> _loadAccounts() async {
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final enabledAccountIds = prefs.getStringList('enabled_accounts') ?? ['ecocash'];

      // Create account list with enabled status
      _accounts = FinancialAccount.availableAccounts.map((account) {
        return account.copyWith(
          isEnabled: enabledAccountIds.contains(account.id),
        );
      }).toList();

      // Count messages for enabled accounts
      await _countMessages();
    } catch (e) {
      debugPrint('Error loading accounts: $e');
    }

    setState(() => _isLoading = false);
  }

  Future<void> _countMessages() async {
    final hasPermission = await _smsPermission.hasPermission();
    if (!hasPermission) return;

    setState(() => _isCounting = true);

    try {
      final endDate = DateTime.now();
      final startDate = endDate.subtract(const Duration(days: 90));

      for (final account in _accounts) {
        final provider = _getProviderForAccount(account.id);
        if (provider != null) {
          final count = await _smsReader.getMessageCount(
            startDate: startDate,
            endDate: endDate,
            providers: [provider],
          );
          _messageCounts[account.id] = count;
        }
      }
    } catch (e) {
      debugPrint('Error counting messages: $e');
    }

    setState(() => _isCounting = false);
  }

  SmsProvider? _getProviderForAccount(String accountId) {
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

  Future<void> _toggleAccount(FinancialAccount account) async {
    final index = _accounts.indexWhere((a) => a.id == account.id);
    if (index == -1) return;

    setState(() {
      _accounts[index] = account.copyWith(isEnabled: !account.isEnabled);
    });

    // Save to preferences
    final prefs = await SharedPreferences.getInstance();
    final enabledIds = _accounts
        .where((a) => a.isEnabled)
        .map((a) => a.id)
        .toList();
    await prefs.setStringList('enabled_accounts', enabledIds);
  }

  List<FinancialAccount> get _enabledAccounts =>
      _accounts.where((a) => a.isEnabled).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Financial Accounts'),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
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
                        Icon(Icons.info_outline,
                            color: AppColors.infoBlue, size: 28),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Select Your Accounts',
                                style: TextStyle(
                                  color: AppColors.infoBlue,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Choose which financial accounts to include in your credit score calculation.',
                                style: TextStyle(
                                  color: AppColors.infoBlue,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Mobile Money Section
                  Text(
                    'Mobile Money',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Link your mobile money accounts to track transactions',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 16),

                  ..._accounts
                      .where((a) => a.type == FinancialAccountType.mobileMoney)
                      .map((account) => _buildAccountCard(account)),

                  const SizedBox(height: 24),

                  // Bank Accounts Section
                  Text(
                    'Bank Accounts',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Connect your bank accounts via SMS notifications',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 16),

                  ..._accounts
                      .where((a) => a.type == FinancialAccountType.bank)
                      .map((account) => _buildAccountCard(account)),

                  const SizedBox(height: 32),

                  // Summary Card
                  if (_enabledAccounts.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.successGreen.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.successGreen.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.check_circle,
                                  color: AppColors.successGreen, size: 24),
                              const SizedBox(width: 12),
                              Text(
                                '${_enabledAccounts.length} Account${_enabledAccounts.length == 1 ? '' : 's'} Selected',
                                style: TextStyle(
                                  color: AppColors.successGreen,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _enabledAccounts.map((account) {
                              return Chip(
                                avatar: Icon(account.icon,
                                    size: 16, color: account.color),
                                label: Text(account.name),
                                backgroundColor: account.color.withValues(alpha: 0.1),
                                side: BorderSide(color: account.color.withValues(alpha: 0.3)),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 24),

                  // Sync Button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: _enabledAccounts.isEmpty
                          ? null
                          : () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const SmsSyncScreen(),
                                ),
                              );
                            },
                      icon: const Icon(Icons.sync),
                      label: const Text(
                        'Sync Transactions',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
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
                        Icon(Icons.lock_outline,
                            color: Colors.grey[600], size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Your data is processed locally on your device. Only transaction summaries are used for credit scoring.',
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

  Widget _buildAccountCard(FinancialAccount account) {
    final messageCount = _messageCounts[account.id] ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: account.isEnabled
              ? account.color.withValues(alpha: 0.5)
              : Colors.grey[300]!,
          width: account.isEnabled ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: () => _toggleAccount(account),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Provider Icon
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: account.color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  account.icon,
                  color: account.color,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),

              // Account Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      account.typeText,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[600],
                      ),
                    ),
                    if (_isCounting)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: account.color,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Counting messages...',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[500],
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (messageCount > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '$messageCount message${messageCount == 1 ? '' : 's'} found (last 90 days)',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.successGreen,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Toggle
              Switch(
                value: account.isEnabled,
                onChanged: (_) => _toggleAccount(account),
                activeTrackColor: account.color.withValues(alpha: 0.5),
                activeThumbColor: account.color,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
