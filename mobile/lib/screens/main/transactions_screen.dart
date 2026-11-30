import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/colors.dart';
import '../../models/transaction.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final Set<int> _selectedTransactions = {};
  bool _isSelectionMode = false;
  String _filterStatus = 'all';
  String _sortBy = 'date_desc';

  // Mock data - replace with actual data from provider/service
  List<Transaction> get _allTransactions => _generateMockTransactions();

  List<Transaction> get _filteredTransactions {
    var transactions = _allTransactions;

    // Filter by status
    if (_filterStatus != 'all') {
      transactions = transactions.where((t) {
        switch (_filterStatus) {
          case 'verified':
            return t.status == TransactionStatus.verified;
          case 'pending':
            return t.status == TransactionStatus.pending;
          case 'failed':
            return t.status == TransactionStatus.failed;
          case 'processing':
            return t.status == TransactionStatus.processing;
          default:
            return true;
        }
      }).toList();
    }

    // Sort
    switch (_sortBy) {
      case 'date_desc':
        transactions.sort((a, b) => b.date.compareTo(a.date));
        break;
      case 'date_asc':
        transactions.sort((a, b) => a.date.compareTo(b.date));
        break;
      case 'amount_desc':
        transactions.sort((a, b) => b.amount.compareTo(a.amount));
        break;
      case 'amount_asc':
        transactions.sort((a, b) => a.amount.compareTo(b.amount));
        break;
    }

    return transactions;
  }

  void _toggleSelection(int transactionId) {
    setState(() {
      if (_selectedTransactions.contains(transactionId)) {
        _selectedTransactions.remove(transactionId);
        if (_selectedTransactions.isEmpty) {
          _isSelectionMode = false;
        }
      } else {
        _selectedTransactions.add(transactionId);
      }
    });
  }

  void _startSelectionMode(int transactionId) {
    setState(() {
      _isSelectionMode = true;
      _selectedTransactions.add(transactionId);
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedTransactions.clear();
      _isSelectionMode = false;
    });
  }

  void _selectAll() {
    setState(() {
      _selectedTransactions.clear();
      _selectedTransactions.addAll(_filteredTransactions.map((t) => t.id));
    });
  }

  void _handleReupload() {
    final count = _selectedTransactions.length;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text('Reuploading $count transaction${count > 1 ? 's' : ''}...'),
        backgroundColor: AppColors.infoBlue,
      ),
    );
    // TODO: Implement actual reupload logic
    _clearSelection();
  }

  void _handleDelete() {
    final count = _selectedTransactions.length;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Transactions'),
        content: Text(
          'Are you sure you want to delete $count transaction${count > 1 ? 's' : ''}? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // TODO: Implement actual delete logic
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content:
                      Text('Deleted $count transaction${count > 1 ? 's' : ''}'),
                  backgroundColor: AppColors.dangerRed,
                ),
              );
              _clearSelection();
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.dangerRed),
            ),
          ),
        ],
      ),
    );
  }

  void _handleVerify() {
    final count = _selectedTransactions.length;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Verifying $count transaction${count > 1 ? 's' : ''}...'),
        backgroundColor: AppColors.successGreen,
      ),
    );
    // TODO: Implement actual verify logic
    _clearSelection();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: _isSelectionMode ? _buildSelectionAppBar() : _buildNormalAppBar(),
      body: Column(
        children: [
          // Filter and Sort Bar
          _buildFilterBar(),

          // Transactions List
          Expanded(
            child: _filteredTransactions.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _filteredTransactions.length,
                    itemBuilder: (context, index) {
                      final transaction = _filteredTransactions[index];
                      final isSelected =
                          _selectedTransactions.contains(transaction.id);

                      return _buildTransactionCard(transaction, isSelected);
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: _isSelectionMode ? null : _buildFAB(),
    );
  }

  PreferredSizeWidget _buildNormalAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: AppColors.textDark),
        onPressed: () => Navigator.pop(context),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Transactions',
            style: TextStyle(
              color: AppColors.textDark,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            '${_filteredTransactions.length} total',
            style: const TextStyle(
              color: AppColors.textGray,
              fontSize: 12,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.search, color: AppColors.textDark),
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Search coming soon')),
            );
          },
        ),
      ],
    );
  }

  PreferredSizeWidget _buildSelectionAppBar() {
    return AppBar(
      backgroundColor: AppColors.primaryBlue,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.close, color: Colors.white),
        onPressed: _clearSelection,
      ),
      title: Text(
        '${_selectedTransactions.length} selected',
        style: const TextStyle(color: Colors.white),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.select_all, color: Colors.white),
          onPressed: _selectAll,
          tooltip: 'Select all',
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, color: Colors.white),
          onSelected: (value) {
            switch (value) {
              case 'reupload':
                _handleReupload();
                break;
              case 'verify':
                _handleVerify();
                break;
              case 'delete':
                _handleDelete();
                break;
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'reupload',
              child: Row(
                children: [
                  Icon(Icons.cloud_upload, color: AppColors.infoBlue),
                  SizedBox(width: 12),
                  Text('Reupload'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'verify',
              child: Row(
                children: [
                  Icon(Icons.verified, color: AppColors.successGreen),
                  SizedBox(width: 12),
                  Text('Mark as Verified'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete, color: AppColors.dangerRed),
                  SizedBox(width: 12),
                  Text('Delete'),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Filter by status
          Expanded(
            child: _buildFilterChip(
              label: _getFilterLabel(),
              icon: Icons.filter_list,
              onTap: _showFilterDialog,
            ),
          ),
          const SizedBox(width: 8),
          // Sort
          Expanded(
            child: _buildFilterChip(
              label: _getSortLabel(),
              icon: Icons.sort,
              onTap: _showSortDialog,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.borderGray),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: AppColors.primaryBlue),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getFilterLabel() {
    switch (_filterStatus) {
      case 'verified':
        return 'Verified';
      case 'pending':
        return 'Pending';
      case 'failed':
        return 'Failed';
      case 'processing':
        return 'Processing';
      default:
        return 'All Status';
    }
  }

  String _getSortLabel() {
    switch (_sortBy) {
      case 'date_desc':
        return 'Newest First';
      case 'date_asc':
        return 'Oldest First';
      case 'amount_desc':
        return 'Highest Amount';
      case 'amount_asc':
        return 'Lowest Amount';
      default:
        return 'Sort';
    }
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter by Status'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildFilterOption('all', 'All Transactions'),
            _buildFilterOption('verified', 'Verified'),
            _buildFilterOption('pending', 'Pending'),
            _buildFilterOption('processing', 'Processing'),
            _buildFilterOption('failed', 'Failed'),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterOption(String value, String label) {
    return RadioListTile<String>(
      title: Text(label),
      value: value,
      groupValue: _filterStatus,
      onChanged: (val) {
        setState(() {
          _filterStatus = val!;
        });
        Navigator.pop(context);
      },
      activeColor: AppColors.primaryBlue,
    );
  }

  void _showSortDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sort Transactions'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildSortOption('date_desc', 'Newest First'),
            _buildSortOption('date_asc', 'Oldest First'),
            _buildSortOption('amount_desc', 'Highest Amount'),
            _buildSortOption('amount_asc', 'Lowest Amount'),
          ],
        ),
      ),
    );
  }

  Widget _buildSortOption(String value, String label) {
    return RadioListTile<String>(
      title: Text(label),
      value: value,
      groupValue: _sortBy,
      onChanged: (val) {
        setState(() {
          _sortBy = val!;
        });
        Navigator.pop(context);
      },
      activeColor: AppColors.primaryBlue,
    );
  }

  Widget _buildTransactionCard(Transaction transaction, bool isSelected) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? AppColors.primaryBlue : Colors.transparent,
          width: 2,
        ),
      ),
      child: InkWell(
        onTap: () {
          if (_isSelectionMode) {
            _toggleSelection(transaction.id);
          } else {
            _showTransactionDetails(transaction);
          }
        },
        onLongPress: () {
          if (!_isSelectionMode) {
            _startSelectionMode(transaction.id);
          }
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Selection checkbox (only in selection mode)
              if (_isSelectionMode)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Checkbox(
                    value: isSelected,
                    onChanged: (_) => _toggleSelection(transaction.id),
                    activeColor: AppColors.primaryBlue,
                  ),
                ),

              // Icon
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: transaction.typeColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  transaction.typeIcon,
                  color: transaction.typeColor,
                  size: 24,
                ),
              ),

              const SizedBox(width: 12),

              // Transaction details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transaction.description,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.circle,
                          size: 8,
                          color: transaction.statusColor,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          transaction.statusText,
                          style: TextStyle(
                            color: transaction.statusColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          '•',
                          style: TextStyle(
                            color: AppColors.textGray,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          DateFormat('MMM dd, yyyy').format(transaction.date),
                          style: const TextStyle(
                            color: AppColors.textGray,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    if (transaction.platform != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        transaction.platform!,
                        style: const TextStyle(
                          color: AppColors.textGray,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Amount
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${transaction.isOutgoing ? '-' : '+'}USD ${transaction.amount.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: transaction.typeColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    transaction.typeText,
                    style: const TextStyle(
                      color: AppColors.textGray,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 80,
            color: AppColors.textGray.withOpacity(0.3),
          ),
          const SizedBox(height: 16),
          Text(
            _filterStatus == 'all'
                ? 'No transactions yet'
                : 'No ${_getFilterLabel().toLowerCase()} transactions',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textGray,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _filterStatus == 'all'
                ? 'Sync your mobile money to get started'
                : 'Try changing the filter',
            style: const TextStyle(
              color: AppColors.textGray,
            ),
          ),
        ],
      ),
    );
  }

  Widget? _buildFAB() {
    return FloatingActionButton.extended(
      onPressed: () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sync transactions coming soon')),
        );
      },
      backgroundColor: AppColors.primaryBlue,
      icon: const Icon(Icons.sync),
      label: const Text('Sync'),
    );
  }

  void _showTransactionDetails(Transaction transaction) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderGray,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Transaction Details',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 24),
              _buildDetailRow('Description', transaction.description),
              _buildDetailRow(
                  'Amount', 'USD ${transaction.amount.toStringAsFixed(2)}'),
              _buildDetailRow('Type', transaction.typeText),
              _buildDetailRow(
                  'Date', DateFormat('MMMM dd, yyyy').format(transaction.date)),
              _buildDetailRow(
                  'Time', DateFormat('hh:mm a').format(transaction.date)),
              if (transaction.platform != null)
                _buildDetailRow('Platform', transaction.platform!),
              if (transaction.referenceNumber != null)
                _buildDetailRow('Reference', transaction.referenceNumber!),
              if (transaction.sender != null)
                _buildDetailRow('Sender', transaction.sender!),
              if (transaction.recipient != null)
                _buildDetailRow('Recipient', transaction.recipient!),
              _buildDetailRow(
                'Status',
                transaction.statusText,
                valueColor: transaction.statusColor,
              ),
              const SizedBox(height: 24),
              if (transaction.status == TransactionStatus.failed ||
                  transaction.status == TransactionStatus.pending)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _handleReupload();
                    },
                    icon: const Icon(Icons.cloud_upload),
                    label: const Text('Reupload Transaction'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textGray,
              fontSize: 14,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: valueColor ?? AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  // Mock data generator
  List<Transaction> _generateMockTransactions() {
    final now = DateTime.now();
    return [
      Transaction(
        id: 1,
        description: 'Salary Payment from ABC Corp',
        amount: 850.00,
        date: now.subtract(const Duration(days: 1)),
        type: TransactionType.received,
        status: TransactionStatus.verified,
        sender: 'ABC Corporation',
        platform: 'EcoCash',
        referenceNumber: 'EC123456789',
        createdAt: now.subtract(const Duration(days: 1)),
        verifiedAt: now,
      ),
      Transaction(
        id: 2,
        description: 'ZESA Bill Payment',
        amount: 45.00,
        date: now.subtract(const Duration(days: 2)),
        type: TransactionType.billPayment,
        status: TransactionStatus.verified,
        recipient: 'ZESA Holdings',
        platform: 'EcoCash',
        referenceNumber: 'EC123456788',
        createdAt: now.subtract(const Duration(days: 2)),
        verifiedAt: now.subtract(const Duration(days: 1)),
      ),
      Transaction(
        id: 3,
        description: 'Sent Money to John Doe',
        amount: 120.00,
        date: now.subtract(const Duration(days: 3)),
        type: TransactionType.sent,
        status: TransactionStatus.pending,
        recipient: 'John Doe',
        platform: 'OneMoney',
        referenceNumber: 'OM987654321',
        createdAt: now.subtract(const Duration(days: 3)),
      ),
      Transaction(
        id: 4,
        description: 'Airtime Purchase',
        amount: 5.00,
        date: now.subtract(const Duration(days: 4)),
        type: TransactionType.airtime,
        status: TransactionStatus.verified,
        platform: 'EcoCash',
        referenceNumber: 'EC123456787',
        createdAt: now.subtract(const Duration(days: 4)),
        verifiedAt: now.subtract(const Duration(days: 3)),
      ),
      Transaction(
        id: 5,
        description: 'Cash Withdrawal at Agent',
        amount: 200.00,
        date: now.subtract(const Duration(days: 5)),
        type: TransactionType.withdrawal,
        status: TransactionStatus.failed,
        platform: 'EcoCash',
        referenceNumber: 'EC123456786',
        createdAt: now.subtract(const Duration(days: 5)),
      ),
      Transaction(
        id: 6,
        description: 'Received from Jane Smith',
        amount: 75.50,
        date: now.subtract(const Duration(days: 6)),
        type: TransactionType.received,
        status: TransactionStatus.processing,
        sender: 'Jane Smith',
        platform: 'EcoCash',
        referenceNumber: 'EC123456785',
        createdAt: now.subtract(const Duration(days: 6)),
      ),
      Transaction(
        id: 7,
        description: 'Municipal Rates Payment',
        amount: 30.00,
        date: now.subtract(const Duration(days: 7)),
        type: TransactionType.billPayment,
        status: TransactionStatus.verified,
        recipient: 'City Council',
        platform: 'OneMoney',
        referenceNumber: 'OM987654320',
        createdAt: now.subtract(const Duration(days: 7)),
        verifiedAt: now.subtract(const Duration(days: 6)),
      ),
    ];
  }
}
