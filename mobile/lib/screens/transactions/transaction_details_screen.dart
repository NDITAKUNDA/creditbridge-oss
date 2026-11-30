import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/constants/colors.dart';
import '../../models/transaction.dart';
import '../../providers/transaction_provider.dart';

/// Screen for displaying detailed information about a transaction
class TransactionDetailsScreen extends StatelessWidget {
  final Transaction transaction;

  const TransactionDetailsScreen({
    super.key,
    required this.transaction,
  });

  @override
  Widget build(BuildContext context) {
    final isIncome = transaction.type == TransactionType.received ||
        transaction.type == TransactionType.deposit;
    final color = isIncome ? AppColors.successGreen : AppColors.dangerRed;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction Details'),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) => _handleMenuAction(context, value),
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit, size: 20),
                    SizedBox(width: 12),
                    Text('Edit Transaction'),
                  ],
                ),
              ),
              if (transaction.status != TransactionStatus.verified)
                const PopupMenuItem(
                  value: 'verify',
                  child: Row(
                    children: [
                      Icon(Icons.verified, size: 20),
                      SizedBox(width: 12),
                      Text('Mark as Verified'),
                    ],
                  ),
                ),
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete, size: 20, color: AppColors.dangerRed),
                    SizedBox(width: 12),
                    Text('Delete Transaction',
                        style: TextStyle(color: AppColors.dangerRed)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [color, color.withValues(alpha: 0.7)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    _getTransactionIcon(transaction.type),
                    size: 64,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '${isIncome ? '+' : '-'}${_formatCurrency(transaction.amount)}',
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _getTypeName(transaction.type),
                    style: const TextStyle(
                      fontSize: 18,
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _getStatusName(transaction.status),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Details Section
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Transaction Information',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),

                  _buildDetailRow(
                    'Description',
                    transaction.description,
                    Icons.description,
                  ),

                  if (transaction.platform != null)
                    _buildDetailRow(
                      'Platform',
                      transaction.platform!,
                      Icons.account_balance,
                    ),

                  _buildDetailRow(
                    'Date & Time',
                    _formatFullDate(transaction.date),
                    Icons.calendar_today,
                  ),

                  if (transaction.recipient != null)
                    _buildDetailRow(
                      'Recipient',
                      transaction.recipient!,
                      Icons.person,
                      copyable: true,
                    ),

                  if (transaction.sender != null)
                    _buildDetailRow(
                      'Sender',
                      transaction.sender!,
                      Icons.person_outline,
                      copyable: true,
                    ),

                  if (transaction.referenceNumber != null)
                    _buildDetailRow(
                      'Reference Number',
                      transaction.referenceNumber!,
                      Icons.confirmation_number,
                      copyable: true,
                    ),

                  _buildDetailRow(
                    'Transaction Type',
                    _getTypeName(transaction.type),
                    Icons.category,
                  ),

                  _buildDetailRow(
                    'Status',
                    _getStatusName(transaction.status),
                    Icons.info,
                    valueColor: _getStatusColor(transaction.status),
                  ),

                  const SizedBox(height: 24),

                  // Metadata Section
                  const Text(
                    'Metadata',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),

                  _buildDetailRow(
                    'Created At',
                    _formatFullDate(transaction.createdAt),
                    Icons.access_time,
                  ),

                  if (transaction.verifiedAt != null)
                    _buildDetailRow(
                      'Verified At',
                      _formatFullDate(transaction.verifiedAt!),
                      Icons.verified,
                    ),

                  _buildDetailRow(
                    'Transaction ID',
                    transaction.id.toString(),
                    Icons.tag,
                    copyable: true,
                    isMonospace: true,
                  ),

                  const SizedBox(height: 32),

                  // Action Buttons
                  if (transaction.status != TransactionStatus.verified)
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: () => _verifyTransaction(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.successGreen,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.verified),
                        label: const Text('Mark as Verified'),
                      ),
                    ),

                  const SizedBox(height: 12),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: () => _deleteTransaction(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.dangerRed,
                        side: const BorderSide(color: AppColors.dangerRed),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.delete),
                      label: const Text('Delete Transaction'),
                    ),
                  ),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    String label,
    String value,
    IconData icon, {
    bool copyable = false,
    bool isMonospace = false,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.grey[600]),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: valueColor ?? AppColors.textDark,
                    fontFamily: isMonospace ? 'Courier' : null,
                  ),
                ),
              ],
            ),
          ),
          if (copyable)
            IconButton(
              icon: Icon(Icons.copy, size: 18, color: Colors.grey[600]),
              onPressed: () => _copyToClipboard(value),
              tooltip: 'Copy to clipboard',
            ),
        ],
      ),
    );
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    // Note: In a real app, you'd show a snackbar here
  }

  void _handleMenuAction(BuildContext context, String action) {
    switch (action) {
      case 'edit':
        // TODO: Navigate to edit screen
        break;
      case 'verify':
        _verifyTransaction(context);
        break;
      case 'delete':
        _deleteTransaction(context);
        break;
    }
  }

  void _verifyTransaction(BuildContext context) {
    // Status updates are managed server-side; just show feedback
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Transaction verification is managed by the server'),
      ),
    );
    Navigator.pop(context);
  }

  void _deleteTransaction(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Transaction'),
        content: const Text(
          'Are you sure you want to delete this transaction? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final provider =
                  Provider.of<TransactionProvider>(context, listen: false);
              provider.deleteTransaction(transaction.id);
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Close details screen
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.dangerRed,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  IconData _getTransactionIcon(TransactionType type) {
    switch (type) {
      case TransactionType.sent:
        return Icons.arrow_upward;
      case TransactionType.received:
        return Icons.arrow_downward;
      case TransactionType.billPayment:
        return Icons.receipt;
      case TransactionType.airtime:
        return Icons.phone_android;
      case TransactionType.withdrawal:
        return Icons.money;
      case TransactionType.deposit:
        return Icons.account_balance;
      case TransactionType.other:
        return Icons.swap_horiz;
    }
  }

  String _getTypeName(TransactionType type) {
    switch (type) {
      case TransactionType.sent:
        return 'Money Sent';
      case TransactionType.received:
        return 'Money Received';
      case TransactionType.billPayment:
        return 'Bill Payment';
      case TransactionType.airtime:
        return 'Airtime Purchase';
      case TransactionType.withdrawal:
        return 'Cash Withdrawal';
      case TransactionType.deposit:
        return 'Cash Deposit';
      case TransactionType.other:
        return 'Other Transaction';
    }
  }

  String _getStatusName(TransactionStatus status) {
    switch (status) {
      case TransactionStatus.pending:
        return 'Pending';
      case TransactionStatus.verified:
        return 'Verified';
      case TransactionStatus.failed:
        return 'Failed';
      case TransactionStatus.processing:
        return 'Processing';
    }
  }

  Color _getStatusColor(TransactionStatus status) {
    switch (status) {
      case TransactionStatus.pending:
        return AppColors.warningOrange;
      case TransactionStatus.verified:
        return AppColors.successGreen;
      case TransactionStatus.failed:
        return AppColors.dangerRed;
      case TransactionStatus.processing:
        return AppColors.infoBlue;
    }
  }

  String _formatCurrency(double amount) {
    final formatter = NumberFormat.currency(symbol: '\$', decimalDigits: 2);
    return formatter.format(amount.abs());
  }

  String _formatFullDate(DateTime date) {
    return DateFormat('EEEE, MMMM d, yyyy \'at\' h:mm a').format(date);
  }
}
