import 'package:flutter/foundation.dart';
import '../models/credit_score.dart';
import '../models/credit_score_factor.dart';
import '../models/credit_score_insights.dart';
import '../services/credit_score_api_service.dart';
import '../services/credit_score_service.dart';

/// Provider for managing credit score state via API
class CreditScoreProvider extends ChangeNotifier {
  final CreditScoreApiService _apiService = CreditScoreApiService();

  // State
  CreditScore? _currentScore;
  List<CreditScoreFactor> _factors = [];
  CreditScoreInsights? _insights;
  List<CreditScore> _history = [];
  bool _isCalculating = false;
  bool _isLoading = false;
  String? _errorMessage;

  // Getters
  CreditScore? get currentScore => _currentScore;
  List<CreditScoreFactor> get factors => _factors;
  CreditScoreInsights? get insights => _insights;
  List<CreditScore> get history => _history;
  bool get isCalculating => _isCalculating;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasScore => _currentScore != null;
  DateTime? get lastCalculatedAt => _currentScore?.calculatedAt;

  /// Bridge getter: wraps API CreditScore into legacy CreditScoreResult for screen compat
  CreditScoreResult? get currentScoreResult {
    if (_currentScore == null) return null;
    return CreditScoreResult(
      score: _currentScore!.score,
      category: _currentScore!.scoreCategory,
      calculatedAt: _currentScore!.calculatedAt,
      factors: _factors.map((f) => ScoreFactor(
        name: f.displayName,
        description: f.description ?? '',
        score: f.value / 100.0,
        weight: f.weight,
        rating: f.rating,
        tip: f.description ?? 'Keep improving this area.',
      )).toList(),
      recommendations: _insights?.tips.asMap().entries.map((e) => ScoreRecommendation(
        title: 'Tip ${e.key + 1}',
        description: e.value,
        icon: 'lightbulb',
        potentialPoints: 0,
        actionType: 'maintain',
      )).toList() ?? [],
      transactionCount: 0,
      accountsUsed: 0,
    );
  }

  /// Calculate credit score via API
  Future<void> calculateScore([dynamic transactions]) async {
    _isCalculating = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentScore = await _apiService.calculate();

      // Load factors inline since calculation returns them
      if (_currentScore!.factors.isNotEmpty) {
        _factors = _currentScore!.factors;
      }

      _errorMessage = null;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isCalculating = false;
      notifyListeners();
    }
  }

  /// Load current credit score from API
  Future<void> loadScore(int userId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentScore = await _apiService.getCurrent(userId);

      if (_currentScore!.factors.isNotEmpty) {
        _factors = _currentScore!.factors;
      }

      _errorMessage = null;
    } catch (e) {
      // 404 means no score yet — not an error state
      if (e.toString().contains('not found')) {
        _currentScore = null;
        _errorMessage = null;
      } else {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load score factors from API
  Future<void> loadFactors(int userId) async {
    try {
      _factors = await _apiService.getFactors(userId);
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to load factors: $e');
    }
  }

  /// Load score insights from API
  Future<void> loadInsights(int userId) async {
    try {
      _insights = await _apiService.getInsights(userId);
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to load insights: $e');
    }
  }

  /// Load score history from API
  Future<void> loadHistory(int userId) async {
    try {
      _history = await _apiService.getHistory(userId);
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to load history: $e');
    }
  }

  /// Load all score data (score + factors + insights + history)
  Future<void> loadAllScoreData(int userId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentScore = await _apiService.getCurrent(userId);
      if (_currentScore!.factors.isNotEmpty) {
        _factors = _currentScore!.factors;
      }
    } catch (e) {
      if (e.toString().contains('not found')) {
        _currentScore = null;
      } else {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      }
    }

    // Load supplementary data (don't fail the whole operation)
    if (_currentScore != null) {
      try { _factors = await _apiService.getFactors(userId); } catch (_) {}
      try { _insights = await _apiService.getInsights(userId); } catch (_) {}
      try { _history = await _apiService.getHistory(userId); } catch (_) {}
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Alias for screen compat — loads from API instead of SharedPreferences
  Future<void> loadSavedScore() async {
    // No-op: screens that call this will also call loadScore/loadAllScoreData
    // This exists to prevent breaking screens that still call it
  }

  /// Get score change from insights
  int get scoreChange => _insights?.scoreChange ?? 0;

  /// Get monthly history for display
  List<ScoreHistoryEntry> getMonthlyHistory({int months = 6}) {
    return _history.take(months).map((s) => ScoreHistoryEntry(
      date: s.calculatedAt,
      score: s.score,
      change: 0,
    )).toList();
  }

  /// Clear all score data
  Future<void> clearScoreData() async {
    _currentScore = null;
    _factors.clear();
    _insights = null;
    _history.clear();
    _errorMessage = null;
    notifyListeners();
  }
}
