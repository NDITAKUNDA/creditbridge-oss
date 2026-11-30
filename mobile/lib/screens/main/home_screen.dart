import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/credit_score_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../models/transaction.dart';
import '../../services/sms_auto_sync_service.dart';
import 'package:intl/intl.dart';
import '../auth/login_screen.dart';
import '../accounts/account_selection_screen.dart';
import '../analytics/analytics_dashboard_screen.dart';
import '../transactions/transaction_dashboard_screen.dart';
import 'upload_documents_screen.dart';
import 'credit_score_details_screen.dart';
import 'settings_screen.dart';
import 'notifications_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Load data and run auto-sync on first open
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
      _runAutoSync();
    });
  }

  Future<void> _runAutoSync() async {
    if (!mounted) return;
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final txProvider = Provider.of<TransactionProvider>(context, listen: false);
    final userId = authProvider.currentUser?.id;
    if (userId == null) return;

    final imported = await SmsAutoSyncService.instance.syncIfNeeded(userId);
    if (imported > 0 && mounted) {
      // Refresh transaction list to show newly imported entries
      await txProvider.loadTransactions(userId, refresh: true);
    }
  }

  Future<void> _loadData() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final creditProvider =
        Provider.of<CreditScoreProvider>(context, listen: false);
    final txProvider = Provider.of<TransactionProvider>(context, listen: false);
    final user = authProvider.currentUser;

    if (user != null) {
      await Future.wait([
        creditProvider.loadAllScoreData(user.id),
        txProvider.loadTransactions(user.id, refresh: true),
      ]);
    }
  }

  Future<void> _calculateScore() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final creditProvider =
        Provider.of<CreditScoreProvider>(context, listen: false);
    final user = authProvider.currentUser;
    if (user == null) return;

    await creditProvider.calculateScore();
    if (!context.mounted) return;
    await creditProvider.loadAllScoreData(user.id);
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final txProvider = Provider.of<TransactionProvider>(context);
    final user = authProvider.currentUser;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hello, ${user?.fullName.split(' ')[0] ?? 'User'}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(
              'Welcome to CreditBridge',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined,
                color: AppColors.textDark),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const NotificationsScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon:
                const Icon(Icons.settings_outlined, color: AppColors.textDark),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const SettingsScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Credit Score Card
              Consumer<CreditScoreProvider>(
                builder: (context, creditProvider, child) {
                  final scoreResult = creditProvider.currentScore;
                  final score = scoreResult?.score ?? 0;
                  final category = scoreResult?.scoreCategory ?? 'No Data';
                  final hasData = scoreResult != null;

                  return Card(
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            AppColors.primaryBlue,
                            AppColors.primaryDark
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'Your Credit Score',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  color: Colors.white,
                                ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            hasData ? score.toString() : '--',
                            style: Theme.of(context)
                                .textTheme
                                .displayLarge
                                ?.copyWith(
                                  color: Colors.white,
                                  fontSize: 48,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: _getScoreCategoryColor(score, hasData),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              hasData ? category : 'Sync to Calculate',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (creditProvider.scoreChange != 0 && hasData)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    creditProvider.scoreChange > 0
                                        ? Icons.trending_up
                                        : Icons.trending_down,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${creditProvider.scoreChange > 0 ? '+' : ''}${creditProvider.scoreChange} pts',
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.9),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          Text(
                            hasData
                                ? 'Score: ${scoreResult.score}/1000'
                                : 'Sync your accounts to get started',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.8),
                                ),
                          ),
                          const SizedBox(height: 16),
                          if (!hasData)
                            ElevatedButton.icon(
                              onPressed: creditProvider.isCalculating
                                  ? null
                                  : _calculateScore,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: AppColors.primaryBlue,
                              ),
                              icon: creditProvider.isCalculating
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation(
                                            AppColors.primaryBlue),
                                      ),
                                    )
                                  : const Icon(Icons.calculate_outlined),
                              label: Text(
                                creditProvider.isCalculating
                                    ? 'Calculating...'
                                    : 'Calculate Credit Score',
                              ),
                            )
                          else
                            ElevatedButton(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const CreditScoreDetailsScreen(),
                                  ),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: AppColors.primaryBlue,
                              ),
                              child: const Text('View Details'),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 24),

              // Quick Stats
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      context,
                      'Transactions',
                      txProvider.totalRecords.toString(),
                      Icons.receipt_long,
                      AppColors.infoBlue,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const TransactionDashboardScreen()),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      context,
                      'Net Balance',
                      _formatCompact(txProvider.balance),
                      txProvider.balance >= 0
                          ? Icons.trending_up
                          : Icons.trending_down,
                      txProvider.balance >= 0
                          ? AppColors.successGreen
                          : AppColors.dangerRed,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const TransactionDashboardScreen()),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      context,
                      'Member Since',
                      user?.createdDate != null
                          ? DateFormat('MMM yyyy').format(user!.createdDate)
                          : 'N/A',
                      Icons.calendar_today,
                      AppColors.warningOrange,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      context,
                      'Platform',
                      _platformName(user?.primaryMobilePlatform),
                      Icons.payment,
                      AppColors.primaryBlue,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Recent Transactions
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Recent Transactions',
                      style: Theme.of(context).textTheme.titleLarge),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const TransactionDashboardScreen()),
                    ),
                    child: const Text('View All'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (txProvider.isLoading)
                const Center(child: CircularProgressIndicator())
              else if (txProvider.allTransactions.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Center(
                      child: Text(
                        'No transactions yet.\nSync your mobile money to get started.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ),
                )
              else
                ...txProvider.allTransactions
                    .take(3)
                    .map((tx) => _buildRecentTransactionTile(tx)),

              const SizedBox(height: 24),

              // Action Cards
              Text(
                'Quick Actions',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),

              _buildActionCard(
                context,
                'Financial Accounts',
                'Manage your connected accounts and sync transactions',
                Icons.account_balance_wallet,
                AppColors.primaryBlue,
                () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AccountSelectionScreen(),
                    ),
                  );
                },
              ),

              const SizedBox(height: 12),

              _buildActionCard(
                context,
                'Upload Documents',
                'Add bank statements and bills to improve score',
                Icons.upload_file,
                AppColors.successGreen,
                () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const UploadDocumentsScreen(),
                    ),
                  );
                },
              ),

              const SizedBox(height: 12),

              _buildActionCard(
                context,
                'Analytics Dashboard',
                'View spending trends and financial insights',
                Icons.analytics,
                AppColors.warningOrange,
                () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AnalyticsDashboardScreen(),
                    ),
                  );
                },
              ),

              const SizedBox(height: 12),

              _buildActionCard(
                context,
                'Share Score',
                'Share your credit score with lenders',
                Icons.share,
                AppColors.infoBlue,
                () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Share score coming soon')),
                  );
                },
              ),

              const SizedBox(height: 24),

              // Logout Button
              OutlinedButton.icon(
                onPressed: () async {
                  await authProvider.logout();
                  if (!context.mounted) return;
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  );
                },
                icon: const Icon(Icons.logout, color: AppColors.dangerRed),
                label: const Text(
                  'Logout',
                  style: TextStyle(color: AppColors.dangerRed),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: const BorderSide(color: AppColors.dangerRed),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentTransactionTile(Transaction tx) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const TransactionDashboardScreen()),
        ),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: tx.typeColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(tx.typeIcon, color: tx.typeColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tx.description.isNotEmpty ? tx.description : tx.typeText,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DateFormat('MMM dd, yyyy').format(tx.date),
                      style: const TextStyle(
                          color: AppColors.textGray, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Text(
                '${tx.isOutgoing ? '-' : '+'}${tx.currency} ${tx.amount.toStringAsFixed(2)}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: tx.typeColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatCompact(double amount) {
    final abs = amount.abs();
    final prefix = amount < 0 ? '-\$' : '\$';
    if (abs >= 1000000) return '$prefix${(abs / 1000000).toStringAsFixed(1)}M';
    if (abs >= 1000) return '$prefix${(abs / 1000).toStringAsFixed(1)}k';
    return '$prefix${abs.toStringAsFixed(2)}';
  }

  String _platformName(int? platform) {
    const names = ['EcoCash', 'OneMoney', 'InnBucks', 'Telecash', 'Other'];
    if (platform == null || platform < 0 || platform >= names.length)
      return 'N/A';
    return names[platform];
  }

  Color _getScoreCategoryColor(int score, bool hasData) {
    if (!hasData) return AppColors.textGray;
    if (score >= 800) return AppColors.primaryBlue;
    if (score >= 740) return AppColors.infoBlue;
    if (score >= 670) return AppColors.successGreen;
    if (score >= 580) return AppColors.warningOrange;
    return AppColors.dangerRed;
  }

  Widget _buildStatCard(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color, {
    VoidCallback? onTap,
  }) {
    final card = Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: card,
      );
    }
    return card;
  }

  Widget _buildActionCard(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontSize: 16,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios,
                  size: 16, color: AppColors.textGray),
            ],
          ),
        ),
      ),
    );
  }
}
