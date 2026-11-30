import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/colors.dart';
import '../../models/credit_score.dart';
import '../../models/ml_cross_check.dart';
import '../../providers/auth_provider.dart';
import '../../providers/credit_score_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../services/credit_score_service.dart';
import '../../services/credit_score_api_service.dart';
import '../accounts/account_selection_screen.dart';

class CreditScoreDetailsScreen extends StatefulWidget {
  const CreditScoreDetailsScreen({super.key});

  @override
  State<CreditScoreDetailsScreen> createState() =>
      _CreditScoreDetailsScreenState();
}

class _CreditScoreDetailsScreenState extends State<CreditScoreDetailsScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scoreAnimation;
  MlCrossCheck? _crossCheck;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    // Safe default so the first build doesn't throw LateInitializationError
    _scoreAnimation = Tween<double>(begin: 0, end: 0).animate(_animationController);

    // Load saved score and calculate if needed
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeScore();
    });
  }

  Future<void> _initializeScore() async {
    final authProvider =
        Provider.of<AuthProvider>(context, listen: false);
    final creditProvider =
        Provider.of<CreditScoreProvider>(context, listen: false);

    final user = authProvider.currentUser;
    if (user != null) {
      await creditProvider.loadAllScoreData(user.id);
      await _loadCrossCheck(user.id);
    }

    // Setup animation
    final score = creditProvider.currentScore?.score ?? 0;
    _scoreAnimation = Tween<double>(
      begin: 0,
      end: score.toDouble(),
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    ));
    _animationController.forward();
  }

  /// Optional: if the cross-check fails, the rest of the screen still works.
  Future<void> _loadCrossCheck(int userId) async {
    try {
      final result = await CreditScoreApiService().getMlCrossCheck(userId);
      if (mounted) setState(() => _crossCheck = result);
    } catch (_) {
      if (mounted) setState(() => _crossCheck = null);
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Color _getScoreColor(int score) {
    if (score >= 800) return AppColors.primaryBlue;
    if (score >= 650) return AppColors.infoBlue;
    if (score >= 500) return AppColors.successGreen;
    if (score >= 300) return AppColors.warningOrange;
    return AppColors.dangerRed;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: Consumer2<CreditScoreProvider, TransactionProvider>(
        builder: (context, creditProvider, transactionProvider, child) {
          final apiScore = creditProvider.currentScore;
          final scoreResult = creditProvider.currentScoreResult;
          final isCalculating = creditProvider.isCalculating;

          if ((isCalculating || creditProvider.isLoading) && apiScore == null) {
            return const Center(child: CircularProgressIndicator());
          }

          final score = apiScore?.score ?? 0;
          final category = apiScore?.scoreCategory ?? 'No Data';
          final scoreColor = _getScoreColor(score);

          return CustomScrollView(
            slivers: [
              _buildAppBar(score, category, scoreColor),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Score Card
                      _buildScoreCard(creditProvider, scoreColor),
                      const SizedBox(height: 24),

                      // Score Range Indicator
                      _buildScoreRangeIndicator(score),
                      const SizedBox(height: 32),

                      // No Data State
                      if (apiScore == null) ...[
                        _buildNoDataCard(),
                        const SizedBox(height: 24),
                      ],

                      // Score Factors
                      if (scoreResult != null) ...[
                        Text(
                          'Score Factors',
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        const SizedBox(height: 16),
                        ...scoreResult.factors
                            .map((factor) => _buildScoreFactor(factor)),
                        const SizedBox(height: 32),

                        // Score Breakdown
                        Text(
                          'Credit Score Breakdown',
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        const SizedBox(height: 16),
                        _buildBreakdownCard(scoreResult.factors),
                        const SizedBox(height: 32),

                        // Recommendations
                        if (scoreResult.recommendations.isNotEmpty) ...[
                          Text(
                            'Recommendations to Improve',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          const SizedBox(height: 16),
                          ...scoreResult.recommendations.map(
                              (rec) => _buildRecommendationCard(rec, context)),
                          const SizedBox(height: 32),
                        ],

                        // Score History
                        if (creditProvider.history.isNotEmpty) ...[
                          Text(
                            'Score History',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          const SizedBox(height: 16),
                          _buildScoreHistoryCard(creditProvider),
                          const SizedBox(height: 32),
                        ],

                        // Data Summary
                        Text(
                          'Data Summary',
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        const SizedBox(height: 16),
                        _buildDataSummaryCard(apiScore!),
                        const SizedBox(height: 32),

                        if (_crossCheck != null) ...[
                          Text(
                            'ML Cross-check',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 16),
                          _buildMlCrossCheckCard(_crossCheck!),
                          const SizedBox(height: 32),
                        ],
                      ],

                      // Share Score Button
                      ElevatedButton.icon(
                        onPressed: apiScore == null
                            ? null
                            : () => _showShareDialog(),
                        icon: const Icon(Icons.share),
                        label: const Text('Share Score with Lenders'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Recalculate Button
                      OutlinedButton.icon(
                        onPressed: isCalculating
                            ? null
                            : () async {
                                await creditProvider.calculateScore();
                                if (!mounted) return;
                                final uid = Provider.of<AuthProvider>(this.context, listen: false).currentUser?.id;
                                if (uid != null) await _loadCrossCheck(uid);
                                // Reset animation
                                _animationController.reset();
                                _scoreAnimation = Tween<double>(
                                  begin: 0,
                                  end: creditProvider.currentScore?.score
                                          .toDouble() ??
                                      300,
                                ).animate(CurvedAnimation(
                                  parent: _animationController,
                                  curve: Curves.easeOutCubic,
                                ));
                                _animationController.forward();
                              },
                        icon: isCalculating
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.refresh),
                        label: Text(
                            isCalculating ? 'Calculating...' : 'Recalculate Score'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),

                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildAppBar(int score, String category, Color scoreColor) {
    return SliverAppBar(
      expandedHeight: 200,
      pinned: true,
      backgroundColor: AppColors.primaryBlue,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      flexibleSpace: FlexibleSpaceBar(
        title: const Text(
          'Credit Score Details',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primaryBlue, AppColors.primaryDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 40),
                AnimatedBuilder(
                  animation: _animationController,
                  builder: (context, child) {
                    return Text(
                      _scoreAnimation.value.toInt().toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 72,
                        fontWeight: FontWeight.bold,
                      ),
                    );
                  },
                ),
                Text(
                  category,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScoreCard(CreditScoreProvider provider, Color scoreColor) {
    final change = provider.scoreChange;
    final lastCalculated = provider.lastCalculatedAt;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Last Updated',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textGray,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      lastCalculated != null
                          ? DateFormat('MMM dd, yyyy').format(lastCalculated)
                          : 'Not calculated yet',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
                if (change != 0)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: (change > 0
                              ? AppColors.successGreen
                              : AppColors.dangerRed)
                          .withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color:
                            change > 0 ? AppColors.successGreen : AppColors.dangerRed,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          change > 0 ? Icons.trending_up : Icons.trending_down,
                          color: change > 0
                              ? AppColors.successGreen
                              : AppColors.dangerRed,
                          size: 20,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${change > 0 ? '+' : ''}$change pts',
                          style: TextStyle(
                            color: change > 0
                                ? AppColors.successGreen
                                : AppColors.dangerRed,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            if (change != 0) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.infoBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline,
                      color: AppColors.infoBlue,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        change > 0
                            ? 'Your score improved by $change points!'
                            : 'Your score decreased by ${change.abs()} points.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.infoBlue,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildScoreRangeIndicator(int score) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Score Range',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 20),
            _buildScoreRange('Poor', '300-579', AppColors.dangerRed,
                score >= 300 && score < 580),
            const SizedBox(height: 8),
            _buildScoreRange('Fair', '580-669', AppColors.warningOrange,
                score >= 580 && score < 670),
            const SizedBox(height: 8),
            _buildScoreRange('Good', '670-739', AppColors.successGreen,
                score >= 670 && score < 740),
            const SizedBox(height: 8),
            _buildScoreRange('Very Good', '740-799', AppColors.infoBlue,
                score >= 740 && score < 800),
            const SizedBox(height: 8),
            _buildScoreRange(
                'Excellent', '800-850', AppColors.primaryBlue, score >= 800),
          ],
        ),
      ),
    );
  }

  Widget _buildScoreRange(
      String label, String range, Color color, bool isActive) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isActive ? color.withValues(alpha: 0.1) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isActive ? color : AppColors.borderGray,
          width: isActive ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ),
          Text(
            range,
            style: TextStyle(
              color: AppColors.textGray,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
          if (isActive) ...[
            const SizedBox(width: 8),
            Icon(Icons.check_circle, color: color, size: 20),
          ],
        ],
      ),
    );
  }

  Widget _buildNoDataCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(Icons.analytics_outlined, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'No Transaction Data',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Sync your mobile money and bank transactions to calculate your credit score.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const AccountSelectionScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.sync),
              label: const Text('Sync Transactions'),
              style: ElevatedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScoreFactor(ScoreFactor factor) {
    final color = _getFactorColor(factor.score);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    factor.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    factor.rating,
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              factor.description,
              style: TextStyle(color: Colors.grey[600], fontSize: 13),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: factor.score,
                backgroundColor: AppColors.borderGray,
                valueColor: AlwaysStoppedAnimation<Color>(color),
                minHeight: 8,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.lightbulb_outline, size: 16, color: Colors.grey[500]),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    factor.tip,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textGray,
                        ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getFactorColor(double score) {
    if (score >= 0.75) return AppColors.successGreen;
    if (score >= 0.5) return AppColors.infoBlue;
    if (score >= 0.25) return AppColors.warningOrange;
    return AppColors.dangerRed;
  }

  Widget _buildBreakdownCard(List<ScoreFactor> factors) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: factors.map((factor) {
            final percentage = (factor.weight * 100).round();
            final color = _getFactorColor(factor.score);
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      factor.name,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: factor.weight,
                        backgroundColor: AppColors.borderGray,
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                        minHeight: 8,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 40,
                    child: Text(
                      '$percentage%',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildRecommendationCard(
      ScoreRecommendation recommendation, BuildContext context) {
    final icon = _getRecommendationIcon(recommendation.icon);
    final color = _getRecommendationColor(recommendation.actionType);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _handleRecommendationTap(recommendation.actionType),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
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
                      recommendation.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      recommendation.description,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textGray,
                          ),
                    ),
                    if (recommendation.potentialPoints > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        '+${recommendation.potentialPoints} potential points',
                        style: TextStyle(
                          color: AppColors.successGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: AppColors.textGray,
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getRecommendationIcon(String icon) {
    switch (icon) {
      case 'sync':
        return Icons.sync;
      case 'add_account':
        return Icons.add_card;
      case 'trending_up':
        return Icons.trending_up;
      case 'account_balance':
        return Icons.account_balance;
      case 'savings':
        return Icons.savings;
      case 'history':
        return Icons.history;
      case 'category':
        return Icons.category;
      default:
        return Icons.info_outline;
    }
  }

  Color _getRecommendationColor(String actionType) {
    switch (actionType) {
      case 'sync':
        return AppColors.primaryBlue;
      case 'diversify':
        return AppColors.infoBlue;
      case 'maintain':
        return AppColors.successGreen;
      case 'upload':
        return AppColors.warningOrange;
      default:
        return AppColors.primaryBlue;
    }
  }

  void _handleRecommendationTap(String actionType) {
    switch (actionType) {
      case 'sync':
      case 'diversify':
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const AccountSelectionScreen(),
          ),
        );
        break;
      default:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Keep up the good work!')),
        );
    }
  }

  Widget _buildScoreHistoryCard(CreditScoreProvider provider) {
    final history = provider.getMonthlyHistory(months: 4);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            for (int i = 0; i < history.length; i++) ...[
              _buildHistoryItem(
                i == 0 ? 'Current' : _getRelativeTime(history[i].date),
                history[i].score,
                '${history[i].change >= 0 ? '+' : ''}${history[i].change}',
                i == 0,
              ),
              if (i < history.length - 1) const Divider(height: 24),
            ],
          ],
        ),
      ),
    );
  }

  String _getRelativeTime(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays < 7) {
      return '${diff.inDays} days ago';
    } else if (diff.inDays < 30) {
      final weeks = (diff.inDays / 7).round();
      return '$weeks week${weeks > 1 ? 's' : ''} ago';
    } else {
      final months = (diff.inDays / 30).round();
      return '$months month${months > 1 ? 's' : ''} ago';
    }
  }

  Widget _buildHistoryItem(
      String period, int score, String change, bool isCurrent) {
    final isPositive = change.startsWith('+') && change != '+0';
    final isNegative = change.startsWith('-');
    final changeColor = isPositive
        ? AppColors.successGreen
        : isNegative
            ? AppColors.dangerRed
            : AppColors.textGray;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                period,
                style: TextStyle(
                  fontWeight: isCurrent ? FontWeight.w600 : FontWeight.normal,
                  color: isCurrent ? AppColors.textDark : AppColors.textGray,
                ),
              ),
              if (isCurrent) ...[
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Current',
                    style: TextStyle(
                      color: AppColors.primaryBlue,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        Text(
          score.toString(),
          style: TextStyle(
            fontSize: isCurrent ? 24 : 20,
            fontWeight: FontWeight.bold,
            color: isCurrent ? AppColors.textDark : AppColors.textGray,
          ),
        ),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: changeColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              if (isPositive || isNegative)
                Icon(
                  isPositive ? Icons.trending_up : Icons.trending_down,
                  color: changeColor,
                  size: 16,
                ),
              const SizedBox(width: 4),
              Text(
                change,
                style: TextStyle(
                  color: changeColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDataSummaryCard(CreditScore result) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _buildSummaryRow('Score', '${result.score}/1000'),
            const Divider(height: 24),
            _buildSummaryRow('Tier', result.scoreCategory),
            const Divider(height: 24),
            _buildSummaryRow('Version', '${result.version}'),
            const Divider(height: 24),
            _buildSummaryRow(
              'Calculated',
              DateFormat('MMM dd, yyyy HH:mm').format(result.calculatedAt),
            ),
            const Divider(height: 24),
            _buildSummaryRow(
              'Expires',
              DateFormat('MMM dd, yyyy').format(result.expiresAt),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMlCrossCheckCard(MlCrossCheck c) {
    final color = c.agrees ? AppColors.successGreen : AppColors.warningOrange;
    final sign = c.differencePoints > 0 ? '+' : '';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(c.agrees ? Icons.check_circle : Icons.warning_amber_rounded, color: color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    c.agrees
                        ? 'The ML model agrees with your score'
                        : 'The ML model differs by more than 50 points',
                    style: TextStyle(fontWeight: FontWeight.bold, color: color),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildSummaryRow('Official score (rule-based)', '${c.ruleBasedScore}'),
            const Divider(height: 24),
            _buildSummaryRow('ML prediction', '${c.mlScore}'),
            const Divider(height: 24),
            _buildSummaryRow('Difference', '$sign${c.differencePoints} points'),
            const SizedBox(height: 16),
            Text(
              'Your official score comes from the transparent formula above. '
              'The ML model was trained on synthetic examples of that formula '
              '(average error ${c.modelMaePoints.toStringAsFixed(1)} points), '
              'so it checks consistency. It does not predict repayment.',
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: Colors.grey[600])),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }

  void _showShareDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Share Credit Score'),
        content: const Text(
          'Would you like to generate a shareable link to your credit score for lenders?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Share link generated successfully!'),
                  backgroundColor: AppColors.successGreen,
                ),
              );
            },
            child: const Text('Generate Link'),
          ),
        ],
      ),
    );
  }
}
