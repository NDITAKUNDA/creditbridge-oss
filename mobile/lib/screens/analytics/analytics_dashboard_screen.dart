import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/constants/colors.dart';
import '../../models/transaction.dart';
import '../../providers/transaction_provider.dart';
import '../../services/transaction_analytics_service.dart';

/// Dashboard showing transaction analytics and trends
class AnalyticsDashboardScreen extends StatefulWidget {
  const AnalyticsDashboardScreen({super.key});

  @override
  State<AnalyticsDashboardScreen> createState() => _AnalyticsDashboardScreenState();
}

class _AnalyticsDashboardScreenState extends State<AnalyticsDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TransactionAnalyticsService _analyticsService = TransactionAnalyticsService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'Accounts'),
            Tab(text: 'Trends'),
          ],
        ),
      ),
      body: Consumer<TransactionProvider>(
        builder: (context, provider, child) {
          final transactions = provider.transactions;

          if (transactions.isEmpty) {
            return _buildEmptyState();
          }

          return TabBarView(
            controller: _tabController,
            children: [
              _buildOverviewTab(transactions),
              _buildAccountsTab(transactions),
              _buildTrendsTab(transactions),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.analytics_outlined, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 24),
          Text(
            'No Data Yet',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Sync your transactions to see analytics',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab(List<Transaction> transactions) {
    final analytics = _analyticsService.calculateAnalytics(transactions);
    final currencySummaries = _analyticsService.getCurrencySummaries(transactions);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPieChartCard(analytics),

          const SizedBox(height: 24),

          // Currency Breakdown
          if (currencySummaries.length > 1) ...[
            Text(
              'By Currency',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            ...currencySummaries.map((summary) => _buildCurrencyCard(summary)),
            const SizedBox(height: 24),
          ],

          // Transaction Type Breakdown
          Text(
            'By Transaction Type',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          _buildTypeBreakdown(analytics),

          const SizedBox(height: 24),

          // Quick Stats
          Text(
            'Quick Stats',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          _buildQuickStats(transactions, analytics),
        ],
      ),
    );
  }

  Widget _buildAccountsTab(List<Transaction> transactions) {
    final accountSummaries = _analyticsService.getAccountSummaries(transactions);

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: accountSummaries.length,
      itemBuilder: (context, index) {
        final summary = accountSummaries[index];
        return _buildAccountCard(summary);
      },
    );
  }

  Widget _buildTrendsTab(List<Transaction> transactions) {
    final monthlyTrends = _analyticsService.getMonthlyTrends(transactions, months: 6);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Monthly Overview',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),

          // Simple bar chart
          _buildMonthlyChart(monthlyTrends),

          const SizedBox(height: 24),

          // Monthly Details
          Text(
            'Monthly Details',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          ...monthlyTrends.reversed.map((month) => _buildMonthCard(month)),
        ],
      ),
    );
  }

  Widget _buildPieChartCard(PeriodAnalytics analytics) {
    final income   = analytics.totalIncome;
    final expenses = analytics.totalExpenses;
    final total    = income + expenses;
    final isPositive = analytics.netBalance >= 0;
    final netColor   = isPositive ? AppColors.successGreen : AppColors.dangerRed;

    // Fallback when there's no data yet
    final sections = total == 0
        ? [PieChartSectionData(value: 1, color: Colors.grey[200]!, radius: 48, showTitle: false)]
        : [
            PieChartSectionData(
              value: income,
              color: AppColors.successGreen,
              radius: 52,
              showTitle: false,
            ),
            PieChartSectionData(
              value: expenses,
              color: AppColors.dangerRed,
              radius: 52,
              showTitle: false,
            ),
          ];

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text('Financial Summary',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            SizedBox(
              height: 200,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    PieChartData(
                      sections: sections,
                      centerSpaceRadius: 64,
                      sectionsSpace: total == 0 ? 0 : 3,
                      startDegreeOffset: -90,
                      pieTouchData: PieTouchData(enabled: false),
                    ),
                  ),
                  // Centre text
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Net Balance',
                          style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                      const SizedBox(height: 2),
                      Text(
                        '${isPositive ? '+' : '-'}${_formatCurrency(analytics.netBalance)}',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold, color: netColor),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Legend row
            Row(
              children: [
                Expanded(child: _buildPieLegend(
                  'Income', income, AppColors.successGreen, Icons.arrow_downward,
                  pct: total > 0 ? income / total : 0,
                )),
                Container(width: 1, height: 40, color: Colors.grey[200]),
                Expanded(child: _buildPieLegend(
                  'Expenses', expenses, AppColors.dangerRed, Icons.arrow_upward,
                  pct: total > 0 ? expenses / total : 0,
                )),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPieLegend(String label, double amount, Color color, IconData icon,
      {required double pct}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 10, height: 10,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
            const Spacer(),
            Text('${(pct * 100).toStringAsFixed(0)}%',
                style: TextStyle(fontSize: 11, color: Colors.grey[500])),
          ]),
          const SizedBox(height: 4),
          Text(_formatCurrency(amount),
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  Widget _buildCurrencyCard(CurrencySummary summary) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primaryBlue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                summary.currency,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: AppColors.primaryBlue,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${summary.transactionCount} transactions',
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        '+${_formatAmount(summary.totalIncome)}',
                        style: const TextStyle(
                          color: AppColors.successGreen,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Text(' / '),
                      Text(
                        '-${_formatAmount(summary.totalExpenses)}',
                        style: const TextStyle(
                          color: AppColors.dangerRed,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Text(
              _formatAmount(summary.netBalance),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: summary.netBalance >= 0
                    ? AppColors.successGreen
                    : AppColors.dangerRed,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeBreakdown(PeriodAnalytics analytics) {
    final types = analytics.countByType.entries.toList();
    types.sort((a, b) => b.value.compareTo(a.value));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: types.map((entry) {
            final type = entry.key;
            final count = entry.value;
            final amount = analytics.amountByType[type] ?? 0;
            final percentage = analytics.transactionCount > 0
                ? (count / analytics.transactionCount * 100)
                : 0;

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _getTypeColor(type).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      _getTypeIcon(type),
                      color: _getTypeColor(type),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _getTypeName(type),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          '$count transactions',
                          style: TextStyle(color: Colors.grey[600], fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _formatCurrency(amount),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '${percentage.toStringAsFixed(1)}%',
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildQuickStats(List<Transaction> transactions, PeriodAnalytics analytics) {
    final avgAmount = _analyticsService.getAverageTransactionAmount(transactions);
    final largest = _analyticsService.getLargestTransaction(transactions);
    final mostFrequent = _analyticsService.getMostFrequentType(transactions);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildStatRow('Total Transactions', '${analytics.transactionCount}'),
            const Divider(),
            _buildStatRow('Average Amount', _formatCurrency(avgAmount)),
            if (largest != null) ...[
              const Divider(),
              _buildStatRow('Largest Transaction', _formatCurrency(largest.amount)),
            ],
            if (mostFrequent != null) ...[
              const Divider(),
              _buildStatRow('Most Common Type', _getTypeName(mostFrequent)),
            ],
            const Divider(),
            _buildStatRow(
              'Date Range',
              '${DateFormat('MMM d').format(analytics.startDate)} - ${DateFormat('MMM d, yyyy').format(analytics.endDate)}',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[600])),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildAccountCard(AccountSummary summary) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _getPlatformColor(summary.platform).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _getPlatformIcon(summary.platform),
                    color: _getPlatformColor(summary.platform),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        summary.platform,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      Text(
                        '${summary.transactionCount} transactions',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                if (summary.lastKnownBalance != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'Balance',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      Text(
                        _formatCurrency(summary.lastKnownBalance!),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Income', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                      Text(
                        '+${_formatCurrency(summary.totalIncome)}',
                        style: const TextStyle(
                          color: AppColors.successGreen,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Expenses', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                      Text(
                        '-${_formatCurrency(summary.totalExpenses)}',
                        style: const TextStyle(
                          color: AppColors.dangerRed,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('Net', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                      Text(
                        _formatCurrency(summary.netBalance),
                        style: TextStyle(
                          color: summary.netBalance >= 0
                              ? AppColors.successGreen
                              : AppColors.dangerRed,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (summary.lastTransactionDate != null) ...[
              const SizedBox(height: 12),
              Text(
                'Last activity: ${DateFormat('MMM d, yyyy').format(summary.lastTransactionDate!)}',
                style: TextStyle(color: Colors.grey[500], fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMonthlyChart(List<MonthlySummary> months) {
    if (months.isEmpty) return const SizedBox.shrink();

    final maxValue = months
        .map((m) => m.income > m.expenses ? m.income : m.expenses)
        .reduce((a, b) => a > b ? a : b);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Legend
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildLegendItem('Income', AppColors.successGreen),
                const SizedBox(width: 24),
                _buildLegendItem('Expenses', AppColors.dangerRed),
              ],
            ),
            const SizedBox(height: 24),
            // Bars
            SizedBox(
              height: 200,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: months.map((month) {
                  final incomeHeight = maxValue > 0 ? (month.income / maxValue * 160) : 0.0;
                  final expenseHeight = maxValue > 0 ? (month.expenses / maxValue * 160) : 0.0;

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Container(
                                width: 12,
                                height: incomeHeight.clamp(4, 160),
                                decoration: BoxDecoration(
                                  color: AppColors.successGreen,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(width: 2),
                              Container(
                                width: 12,
                                height: expenseHeight.clamp(4, 160),
                                decoration: BoxDecoration(
                                  color: AppColors.dangerRed,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            month.monthName,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
      ],
    );
  }

  Widget _buildMonthCard(MonthlySummary month) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primaryBlue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                month.label,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryBlue,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${month.transactionCount} transactions',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        '+${_formatAmount(month.income)}',
                        style: const TextStyle(
                          color: AppColors.successGreen,
                          fontSize: 13,
                        ),
                      ),
                      const Text(' / '),
                      Text(
                        '-${_formatAmount(month.expenses)}',
                        style: const TextStyle(
                          color: AppColors.dangerRed,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('Net', style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                Text(
                  _formatCurrency(month.balance),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: month.balance >= 0
                        ? AppColors.successGreen
                        : AppColors.dangerRed,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Helper methods
  String _formatCurrency(double amount) {
    final formatter = NumberFormat.currency(symbol: '\$', decimalDigits: 2);
    return formatter.format(amount.abs());
  }

  String _formatAmount(double amount) {
    if (amount >= 1000) {
      return '\$${(amount / 1000).toStringAsFixed(1)}k';
    }
    return '\$${amount.toStringAsFixed(0)}';
  }

  Color _getTypeColor(TransactionType type) {
    switch (type) {
      case TransactionType.received:
      case TransactionType.deposit:
        return AppColors.successGreen;
      case TransactionType.sent:
      case TransactionType.billPayment:
      case TransactionType.airtime:
      case TransactionType.withdrawal:
        return AppColors.dangerRed;
      case TransactionType.other:
        return AppColors.textGray;
    }
  }

  IconData _getTypeIcon(TransactionType type) {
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
        return 'Sent';
      case TransactionType.received:
        return 'Received';
      case TransactionType.billPayment:
        return 'Bill Payment';
      case TransactionType.airtime:
        return 'Airtime';
      case TransactionType.withdrawal:
        return 'Withdrawal';
      case TransactionType.deposit:
        return 'Deposit';
      case TransactionType.other:
        return 'Other';
    }
  }

  Color _getPlatformColor(String platform) {
    switch (platform.toLowerCase()) {
      case 'ecocash':
        return const Color(0xFF00A651);
      case 'cabs':
        return const Color(0xFF003087);
      case 'onemoney':
        return const Color(0xFFE31837);
      case 'innbucks':
        return const Color(0xFF6B21A8);
      case 'telecash':
        return const Color(0xFFDC2626);
      default:
        return AppColors.primaryBlue;
    }
  }

  IconData _getPlatformIcon(String platform) {
    switch (platform.toLowerCase()) {
      case 'ecocash':
      case 'onemoney':
      case 'innbucks':
      case 'telecash':
        return Icons.phone_android;
      case 'cabs':
        return Icons.account_balance;
      default:
        return Icons.account_balance_wallet;
    }
  }
}
