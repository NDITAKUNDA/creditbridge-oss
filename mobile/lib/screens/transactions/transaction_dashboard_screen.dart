import 'dart:math' show max;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/constants/colors.dart';
import '../../models/transaction.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/auth_provider.dart';
import 'sms_permission_screen.dart';
import 'sms_sync_screen.dart';
import 'transaction_details_screen.dart';
import 'add_transaction_screen.dart';

enum _Period { week, month, year }

class TransactionDashboardScreen extends StatefulWidget {
  const TransactionDashboardScreen({super.key});

  @override
  State<TransactionDashboardScreen> createState() =>
      _TransactionDashboardScreenState();
}

class _TransactionDashboardScreenState
    extends State<TransactionDashboardScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  _Period _period = _Period.month;
  DateTime _periodAnchor = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadTransactions());
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _loadTransactions() {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final tp = Provider.of<TransactionProvider>(context, listen: false);
    if (auth.currentUser?.id != null) {
      tp.loadTransactions(auth.currentUser!.id, refresh: true);
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final tp = Provider.of<TransactionProvider>(context, listen: false);
      if (auth.currentUser?.id != null && !tp.isLoading) {
        tp.loadMore(auth.currentUser!.id);
      }
    }
  }

  // ── Period range ──────────────────────────────────────────────────────────

  (DateTime, DateTime) get _periodRange {
    final a = _periodAnchor;
    switch (_period) {
      case _Period.week:
        final mon = a.subtract(Duration(days: a.weekday - 1));
        final start = DateTime(mon.year, mon.month, mon.day);
        return (start, start.add(const Duration(days: 6, hours: 23, minutes: 59, seconds: 59)));
      case _Period.month:
        final start = DateTime(a.year, a.month, 1);
        final end = DateTime(a.year, a.month + 1, 0, 23, 59, 59);
        return (start, end);
      case _Period.year:
        return (DateTime(a.year, 1, 1), DateTime(a.year, 12, 31, 23, 59, 59));
    }
  }

  String get _periodLabel {
    final (s, e) = _periodRange;
    switch (_period) {
      case _Period.week:
        return '${DateFormat('MMM d').format(s)} – ${DateFormat('MMM d').format(e)}';
      case _Period.month:
        return DateFormat('MMMM yyyy').format(s);
      case _Period.year:
        return DateFormat('yyyy').format(s);
    }
  }

  void _prevPeriod() => setState(() {
        switch (_period) {
          case _Period.week:
            _periodAnchor = _periodAnchor.subtract(const Duration(days: 7));
          case _Period.month:
            _periodAnchor = DateTime(_periodAnchor.year, _periodAnchor.month - 1);
          case _Period.year:
            _periodAnchor = DateTime(_periodAnchor.year - 1);
        }
      });

  void _nextPeriod() {
    DateTime next;
    switch (_period) {
      case _Period.week:
        next = _periodAnchor.add(const Duration(days: 7));
      case _Period.month:
        next = DateTime(_periodAnchor.year, _periodAnchor.month + 1);
      case _Period.year:
        next = DateTime(_periodAnchor.year + 1);
    }
    if (!next.isAfter(DateTime.now())) setState(() => _periodAnchor = next);
  }

  bool get _isCurrentPeriod {
    final now = DateTime.now();
    switch (_period) {
      case _Period.week:
        final anchor = _periodAnchor.subtract(Duration(days: _periodAnchor.weekday - 1));
        final current = now.subtract(Duration(days: now.weekday - 1));
        return anchor.year == current.year &&
            anchor.month == current.month &&
            anchor.day == current.day;
      case _Period.month:
        return _periodAnchor.year == now.year && _periodAnchor.month == now.month;
      case _Period.year:
        return _periodAnchor.year == now.year;
    }
  }

  // ── Filtering ─────────────────────────────────────────────────────────────

  List<Transaction> _filterByPeriod(List<Transaction> txs) {
    final (s, e) = _periodRange;
    return txs.where((tx) => !tx.date.isBefore(s) && !tx.date.isAfter(e)).toList();
  }

  // ── Chart helpers ─────────────────────────────────────────────────────────

  int get _bucketCount {
    switch (_period) {
      case _Period.week:  return 7;
      case _Period.month: return 5;
      case _Period.year:  return 12;
    }
  }

  List<String> get _chartLabels {
    switch (_period) {
      case _Period.week:
        return ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      case _Period.month:
        return ['W1', 'W2', 'W3', 'W4', 'W5'];
      case _Period.year:
        return ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    }
  }

  int _bucketOf(Transaction tx) {
    final (s, _) = _periodRange;
    switch (_period) {
      case _Period.week:
        return tx.date.difference(s).inDays.clamp(0, 6);
      case _Period.month:
        return ((tx.date.day - 1) ~/ 7).clamp(0, 4);
      case _Period.year:
        return (tx.date.month - 1).clamp(0, 11);
    }
  }

  ({List<double> income, List<double> expense}) _chartData(List<Transaction> txs) {
    final n = _bucketCount;
    final inc = List<double>.filled(n, 0.0);
    final exp = List<double>.filled(n, 0.0);
    for (final tx in txs) {
      final i = _bucketOf(tx);
      if (tx.isOutgoing) {
        exp[i] += tx.amount;
      } else {
        inc[i] += tx.amount;
      }
    }
    return (income: inc, expense: exp);
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transactions'),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.filter_list), onPressed: _showFilterSheet),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (v) {
              if (v == 'sync') _navigateToSmsSync();
              else if (v == 'permission') _navigateToSmsPermission();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'sync',
                child: Row(children: [Icon(Icons.sync, size: 20), SizedBox(width: 12), Text('Sync Past Messages')])),
              const PopupMenuItem(value: 'permission',
                child: Row(children: [Icon(Icons.sms, size: 20), SizedBox(width: 12), Text('SMS Permissions')])),
            ],
          ),
        ],
      ),
      body: Consumer<TransactionProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading && provider.transactions.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (provider.errorMessage != null) {
            return _buildErrorState(provider.errorMessage!);
          }
          if (provider.transactions.isEmpty) {
            return _buildEmptyState();
          }

          final periodTxs = _filterByPeriod(provider.allTransactions);
          final periodIncome   = periodTxs.where((t) => !t.isOutgoing).fold(0.0, (s, t) => s + t.amount);
          final periodExpenses = periodTxs.where((t) =>  t.isOutgoing).fold(0.0, (s, t) => s + t.amount);
          final periodBalance  = periodIncome - periodExpenses;

          // Apply provider search/type filter on top of period filter
          final displayTxs = (provider.hasActiveFilters || provider.searchQuery.isNotEmpty)
              ? _filterByPeriod(provider.transactions)
              : periodTxs;

          return RefreshIndicator(
            onRefresh: () async {
              final auth = Provider.of<AuthProvider>(context, listen: false);
              if (auth.currentUser?.id != null) await provider.refresh(auth.currentUser!.id);
            },
            child: CustomScrollView(
              controller: _scrollController,
              slivers: [
                // Search
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search transactions...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: provider.searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () { _searchController.clear(); provider.clearSearch(); })
                            : null,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        filled: true,
                        fillColor: Colors.grey[100],
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onChanged: provider.searchTransactions,
                    ),
                  ),
                ),

                // Period selector
                SliverToBoxAdapter(child: _buildPeriodSelector()),

                const SliverToBoxAdapter(child: SizedBox(height: 8)),

                // Activity chart
                SliverToBoxAdapter(child: _buildActivityChart(periodTxs)),

                const SliverToBoxAdapter(child: SizedBox(height: 8)),

                // Financial overview (period-aware)
                SliverToBoxAdapter(
                  child: _buildFinancialOverview(periodIncome, periodExpenses, periodBalance),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 8)),

                // Spending breakdown (period-aware)
                SliverToBoxAdapter(child: _buildSpendingBreakdown(periodTxs)),

                const SliverToBoxAdapter(child: SizedBox(height: 8)),

                // Active filter chips
                if (provider.hasActiveFilters || provider.searchQuery.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Wrap(
                        spacing: 8,
                        children: [
                          if (provider.searchQuery.isNotEmpty)
                            Chip(
                              label: Text('Search: ${provider.searchQuery}'),
                              onDeleted: () { _searchController.clear(); provider.clearSearch(); }),
                          if (provider.filterType != null)
                            Chip(
                              label: Text(_getTypeName(provider.filterType!)),
                              onDeleted: () => provider.setFilterType(null)),
                          if (provider.filterPlatform != null)
                            Chip(
                              label: Text(provider.filterPlatform!),
                              onDeleted: () => provider.setFilterPlatform(null)),
                          if (provider.hasActiveFilters)
                            TextButton(
                              onPressed: () { _searchController.clear(); provider.clearFilters(); },
                              child: const Text('Clear All')),
                        ],
                      ),
                    ),
                  ),

                // List header
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Transactions',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                        Text('${displayTxs.length} in period',
                            style: TextStyle(color: Colors.grey[500], fontSize: 13)),
                      ],
                    ),
                  ),
                ),

                // Transaction list
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      if (index == displayTxs.length) {
                        return provider.hasMoreData
                            ? const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()))
                            : const SizedBox.shrink();
                      }
                      return _buildTransactionCard(displayTxs[index]);
                    },
                    childCount: displayTxs.length + (provider.hasMoreData ? 1 : 0),
                  ),
                ),

                const SliverToBoxAdapter(child: SizedBox(height: 80)),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _navigateToAddTransaction,
        backgroundColor: AppColors.primaryBlue,
        icon: const Icon(Icons.add),
        label: const Text('Add Transaction'),
      ),
    );
  }

  // ── Period selector ───────────────────────────────────────────────────────

  Widget _buildPeriodSelector() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              // Segment tabs
              Container(
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    _PeriodTab('Weekly', _Period.week, _period, () => setState(() {
                      _period = _Period.week;
                      _periodAnchor = DateTime.now();
                    })),
                    _PeriodTab('Monthly', _Period.month, _period, () => setState(() {
                      _period = _Period.month;
                      _periodAnchor = DateTime.now();
                    })),
                    _PeriodTab('Yearly', _Period.year, _period, () => setState(() {
                      _period = _Period.year;
                      _periodAnchor = DateTime.now();
                    })),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Navigation
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: _prevPeriod,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                  ),
                  Text(
                    _periodLabel,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  IconButton(
                    icon: Icon(Icons.chevron_right,
                        color: _isCurrentPeriod ? Colors.grey[300] : null),
                    onPressed: _isCurrentPeriod ? null : _nextPeriod,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Activity chart ────────────────────────────────────────────────────────

  Widget _buildActivityChart(List<Transaction> periodTxs) {
    final data   = _chartData(periodTxs);
    final labels = _chartLabels;
    final allVals = [...data.income, ...data.expense];
    final maxVal  = allVals.isNotEmpty ? allVals.reduce(max) : 0.0;

    final barWidth = _period == _Period.year ? 5.0 : 9.0;
    final groupSpace = _period == _Period.year ? 3.0 : 6.0;

    final groups = List.generate(_bucketCount, (i) => BarChartGroupData(
      x: i,
      barsSpace: 2,
      barRods: [
        BarChartRodData(
          toY: data.income[i],
          color: AppColors.successGreen,
          width: barWidth,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
        ),
        BarChartRodData(
          toY: data.expense[i],
          color: AppColors.dangerRed,
          width: barWidth,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
        ),
      ],
    ));

    return Card(
      elevation: 1,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Activity', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Row(children: [
                  _LegendDot(color: AppColors.successGreen, label: 'Income'),
                  const SizedBox(width: 12),
                  _LegendDot(color: AppColors.dangerRed, label: 'Expense'),
                ]),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 160,
              child: maxVal == 0
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.bar_chart_outlined, size: 40, color: Colors.grey[300]),
                          const SizedBox(height: 8),
                          Text('No data for this period',
                              style: TextStyle(color: Colors.grey[400], fontSize: 13)),
                        ],
                      ),
                    )
                  : BarChart(
                      BarChartData(
                        barGroups: groups,
                        maxY: maxVal * 1.3,
                        minY: 0,
                        groupsSpace: groupSpace,
                        barTouchData: BarTouchData(
                          touchTooltipData: BarTouchTooltipData(
                            getTooltipColor: (_) => Colors.blueGrey.shade800,
                            getTooltipItem: (group, _, rod, rodIndex) => BarTooltipItem(
                              '${rodIndex == 0 ? "In" : "Out"}\n\$${rod.toY.toStringAsFixed(0)}',
                              TextStyle(
                                color: rodIndex == 0 ? AppColors.successGreen : AppColors.dangerRed,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        titlesData: FlTitlesData(
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 24,
                              getTitlesWidget: (value, _) {
                                final i = value.toInt();
                                if (i < labels.length) {
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(labels[i],
                                        style: TextStyle(
                                          fontSize: _period == _Period.year ? 9 : 10,
                                          color: Colors.grey[600],
                                        )),
                                  );
                                }
                                return const SizedBox.shrink();
                              },
                            ),
                          ),
                          leftTitles:  const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          topTitles:   const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        ),
                        borderData: FlBorderData(show: false),
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          getDrawingHorizontalLine: (_) =>
                              FlLine(color: Colors.grey.shade200, strokeWidth: 1),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Financial overview ────────────────────────────────────────────────────

  Widget _buildFinancialOverview(double income, double expenses, double balance) {
    final total = income + expenses;
    final incomeRatio = total > 0 ? (income / total).clamp(0.0, 1.0) : 0.5;
    final isPositive  = balance >= 0;

    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Financial Overview',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(_periodLabel,
                      style: const TextStyle(
                          color: AppColors.primaryBlue, fontSize: 11, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _buildAmountColumn('Income', income, AppColors.successGreen, Icons.arrow_downward)),
                Container(width: 1, height: 44, color: AppColors.borderGray),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 16),
                    child: _buildAmountColumn('Expenses', expenses, AppColors.dangerRed, Icons.arrow_upward),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Income/expense ratio bar
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                height: 10,
                child: Row(children: [
                  Flexible(
                    flex: (incomeRatio * 100).round().clamp(1, 99),
                    child: Container(color: AppColors.successGreen),
                  ),
                  Flexible(
                    flex: (100 - (incomeRatio * 100).round()).clamp(1, 99),
                    child: Container(color: AppColors.dangerRed),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 14),
            // Net balance
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: (isPositive ? AppColors.successGreen : AppColors.dangerRed)
                    .withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: (isPositive ? AppColors.successGreen : AppColors.dangerRed)
                      .withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(children: [
                    Icon(isPositive ? Icons.trending_up : Icons.trending_down,
                        color: isPositive ? AppColors.successGreen : AppColors.dangerRed,
                        size: 18),
                    const SizedBox(width: 8),
                    Text('Net Balance',
                        style: TextStyle(
                          color: isPositive ? AppColors.successGreen : AppColors.dangerRed,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        )),
                  ]),
                  Text(
                    '${isPositive ? '+' : ''}${_formatCurrency(balance)}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isPositive ? AppColors.successGreen : AppColors.dangerRed,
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

  Widget _buildAmountColumn(String label, double amount, Color color, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: color, size: 14),
          ),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
        ]),
        const SizedBox(height: 6),
        Text(_formatCurrency(amount),
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }

  // ── Spending breakdown ────────────────────────────────────────────────────

  Widget _buildSpendingBreakdown(List<Transaction> periodTxs) {
    final byType = <TransactionType, double>{};
    for (final tx in periodTxs) {
      if (tx.isOutgoing) byType[tx.type] = (byType[tx.type] ?? 0) + tx.amount;
    }
    if (byType.isEmpty) return const SizedBox.shrink();

    final total  = byType.values.fold(0.0, (a, b) => a + b);
    final sorted = byType.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Spending Breakdown',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Text(_formatCurrency(total),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, color: AppColors.dangerRed, fontSize: 14)),
              ],
            ),
            const SizedBox(height: 4),
            Text('${periodTxs.length} transactions',
                style: TextStyle(color: Colors.grey[500], fontSize: 12)),
            const SizedBox(height: 16),
            ...sorted.map((entry) {
              final pct   = entry.value / total;
              final color = _getTypeColor(entry.key);
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8)),
                      child: Icon(_getTransactionIcon(entry.key), color: color, size: 15),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(_getTypeName(entry.key),
                                  style: const TextStyle(
                                      fontSize: 13, fontWeight: FontWeight.w600)),
                              Row(children: [
                                Text('${(pct * 100).toStringAsFixed(1)}%',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600],
                                        fontWeight: FontWeight.w600)),
                                const SizedBox(width: 8),
                                Text(_formatCurrency(entry.value),
                                    style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                              ]),
                            ],
                          ),
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: pct,
                              backgroundColor: color.withValues(alpha: 0.1),
                              valueColor: AlwaysStoppedAnimation<Color>(color),
                              minHeight: 7,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  // ── Transaction card ──────────────────────────────────────────────────────

  Widget _buildTransactionCard(Transaction transaction) {
    final isIncome  = !transaction.isOutgoing;
    final typeColor = _getTypeColor(transaction.type);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => _navigateToTransactionDetails(transaction),
        child: Container(
          decoration: BoxDecoration(
              border: Border(left: BorderSide(color: typeColor, width: 4))),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 14, 16, 14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                      color: typeColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10)),
                  child: Icon(_getTransactionIcon(transaction.type),
                      color: typeColor, size: 20),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        transaction.description.isNotEmpty
                            ? transaction.description
                            : _getTypeName(transaction.type),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(children: [
                        if (transaction.platform != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlue.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(transaction.platform!,
                                style: const TextStyle(
                                    color: AppColors.primaryBlue,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600)),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Text(_formatDate(transaction.date),
                            style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                      ]),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${isIncome ? '+' : '-'}${_formatCurrency(transaction.amount)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: isIncome ? AppColors.successGreen : AppColors.dangerRed,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                          color: typeColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4)),
                      child: Text(_getTypeName(transaction.type),
                          style: TextStyle(
                              color: typeColor, fontSize: 10, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Empty / Error states ──────────────────────────────────────────────────

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long_outlined, size: 80, color: Colors.grey[300]),
            const SizedBox(height: 24),
            Text('No Transactions Yet',
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[700])),
            const SizedBox(height: 12),
            Text('Start by granting SMS access or adding a transaction manually',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey[600])),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: _navigateToSmsPermission,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              icon: const Icon(Icons.sms),
              label: const Text('Enable SMS Parsing'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _navigateToAddTransaction,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryBlue,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Add Manually'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 80, color: Colors.red[300]),
            const SizedBox(height: 24),
            Text('Error Loading Transactions',
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey[700])),
            const SizedBox(height: 12),
            Text(message,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey[600])),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadTransactions,
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue, foregroundColor: Colors.white),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  // ── Navigation ────────────────────────────────────────────────────────────

  void _showFilterSheet() => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (_) => _FilterSheet(),
      );

  void _navigateToSmsPermission() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const SmsPermissionScreen()));
    _loadTransactions();
  }

  void _navigateToSmsSync() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const SmsSyncScreen()));
    _loadTransactions();
  }

  void _navigateToAddTransaction() async =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => const AddTransactionScreen()));

  void _navigateToTransactionDetails(Transaction tx) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => TransactionDetailsScreen(transaction: tx)));

  // ── Helpers ───────────────────────────────────────────────────────────────

  Color _getTypeColor(TransactionType type) {
    switch (type) {
      case TransactionType.sent:        return AppColors.dangerRed;
      case TransactionType.received:    return AppColors.successGreen;
      case TransactionType.billPayment: return AppColors.warningOrange;
      case TransactionType.airtime:     return AppColors.infoBlue;
      case TransactionType.withdrawal:  return AppColors.primaryDark;
      case TransactionType.deposit:     return AppColors.primaryBlue;
      case TransactionType.other:       return AppColors.textGray;
    }
  }

  IconData _getTransactionIcon(TransactionType type) {
    switch (type) {
      case TransactionType.sent:        return Icons.arrow_upward;
      case TransactionType.received:    return Icons.arrow_downward;
      case TransactionType.billPayment: return Icons.receipt;
      case TransactionType.airtime:     return Icons.phone_android;
      case TransactionType.withdrawal:  return Icons.money;
      case TransactionType.deposit:     return Icons.account_balance;
      case TransactionType.other:       return Icons.swap_horiz;
    }
  }

  String _getTypeName(TransactionType type) {
    switch (type) {
      case TransactionType.sent:        return 'Sent';
      case TransactionType.received:    return 'Received';
      case TransactionType.billPayment: return 'Bill Payment';
      case TransactionType.airtime:     return 'Airtime';
      case TransactionType.withdrawal:  return 'Withdrawal';
      case TransactionType.deposit:     return 'Deposit';
      case TransactionType.other:       return 'Other';
    }
  }

  String _formatCurrency(double amount) =>
      NumberFormat.currency(symbol: '\$', decimalDigits: 2).format(amount.abs());

  String _formatDate(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inDays == 0) return 'Today ${DateFormat.jm().format(date)}';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7)  return DateFormat('EEEE').format(date);
    return DateFormat('MMM d, yyyy').format(date);
  }
}

// ── Supporting widgets ─────────────────────────────────────────────────────

class _PeriodTab extends StatelessWidget {
  final String label;
  final _Period period;
  final _Period selected;
  final VoidCallback onTap;

  const _PeriodTab(this.label, this.period, this.selected, this.onTap);

  @override
  Widget build(BuildContext context) {
    final isSelected = period == selected;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryBlue : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              color: isSelected ? Colors.white : Colors.grey[600],
            ),
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(
          width: 10, height: 10,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 4),
      Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
    ]);
  }
}

// ── Filter sheet ───────────────────────────────────────────────────────────

class _FilterSheet extends StatefulWidget {
  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  TransactionType?   _selectedType;
  String?            _selectedPlatform;
  TransactionStatus? _selectedStatus;

  final _platforms = ['EcoCash', 'OneMoney', 'InnBucks', 'Telecash'];

  @override
  void initState() {
    super.initState();
    final p = Provider.of<TransactionProvider>(context, listen: false);
    _selectedType     = p.filterType;
    _selectedPlatform = p.filterPlatform;
    _selectedStatus   = p.filterStatus;
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, sc) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Filter Transactions',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                TextButton(
                  onPressed: () => setState(() {
                    _selectedType = null;
                    _selectedPlatform = null;
                    _selectedStatus = null;
                  }),
                  child: const Text('Clear All'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Expanded(
              child: ListView(
                controller: sc,
                children: [
                  _filterSection('Transaction Type',
                      TransactionType.values.map((t) => ChoiceChip(
                        label: Text(_typeName(t)),
                        selected: _selectedType == t,
                        onSelected: (s) => setState(() => _selectedType = s ? t : null),
                      )).toList()),
                  const SizedBox(height: 24),
                  _filterSection('Platform',
                      _platforms.map((p) => ChoiceChip(
                        label: Text(p),
                        selected: _selectedPlatform == p,
                        onSelected: (s) => setState(() => _selectedPlatform = s ? p : null),
                      )).toList()),
                  const SizedBox(height: 24),
                  _filterSection('Status',
                      TransactionStatus.values.map((s) => ChoiceChip(
                        label: Text(_statusName(s)),
                        selected: _selectedStatus == s,
                        onSelected: (sel) => setState(() => _selectedStatus = sel ? s : null),
                      )).toList()),
                  const SizedBox(height: 32),
                ],
              ),
            ),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  Provider.of<TransactionProvider>(context, listen: false).setFilters(
                    type: _selectedType,
                    platform: _selectedPlatform,
                    status: _selectedStatus,
                  );
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white),
                child: const Text('Apply Filters'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterSection(String title, List<Widget> chips) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: chips),
      ],
    );
  }

  String _typeName(TransactionType t) {
    switch (t) {
      case TransactionType.sent:        return 'Sent';
      case TransactionType.received:    return 'Received';
      case TransactionType.billPayment: return 'Bill Payment';
      case TransactionType.airtime:     return 'Airtime';
      case TransactionType.withdrawal:  return 'Withdrawal';
      case TransactionType.deposit:     return 'Deposit';
      case TransactionType.other:       return 'Other';
    }
  }

  String _statusName(TransactionStatus s) {
    switch (s) {
      case TransactionStatus.pending:    return 'Pending';
      case TransactionStatus.verified:   return 'Verified';
      case TransactionStatus.failed:     return 'Failed';
      case TransactionStatus.processing: return 'Processing';
    }
  }
}
