import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../models/user_session.dart';
import '../services/auth_api_service.dart';
import '../services/biometric_service.dart';

class AuthProvider extends ChangeNotifier {
  User? _currentUser;
  bool _isAuthenticated = false;
  bool _isLoading = false;
  String? _errorMessage;
  bool _biometricAvailable = false;

  final AuthApiService _authService = AuthApiService();

  User? get currentUser => _currentUser;
  bool get isAuthenticated => _isAuthenticated;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get biometricAvailable => _biometricAvailable;

  AuthProvider() {
    _initBiometric();
  }

  Future<void> _initBiometric() async {
    try {
      final biometricService = BiometricService();
      final status = await biometricService.checkBiometricStatus();
      _biometricAvailable = status == BiometricStatus.available;
    } catch (_) {
      _biometricAvailable = false;
    }
    notifyListeners();
  }

  /// Check if user is already logged in by validating stored token with API
  Future<void> checkAuthStatus() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token != null) {
        // Validate token by fetching current user from API
        final profile = await _authService.getMyProfile();
        _currentUser = profile;
        _isAuthenticated = true;
      }
    } catch (e) {
      // Token invalid or network error — clear auth
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('auth_token');
      await prefs.remove('user_id');
      _currentUser = null;
      _isAuthenticated = false;
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Register new user via API, then auto-login
  Future<bool> register({
    required String fullName,
    required String nationalId,
    required String phoneNumber,
    required DateTime dateOfBirth,
    required String province,
    required String district,
    required String occupationCategory,
    required String primaryMobileMoneyPlatform,
    required String yearsUsingMobileMoney,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Split fullName into first/last
      final nameParts = fullName.trim().split(RegExp(r'\s+'));
      final firstName = nameParts.first;
      final lastName =
          nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';

      // Map string values to int enums for the API
      final occCategory = _mapOccupationToInt(occupationCategory);
      final mobilePlatform = _mapPlatformToInt(primaryMobileMoneyPlatform);
      final years = int.tryParse(yearsUsingMobileMoney) ?? 0;

      // Use phone as username
      final userName = phoneNumber;

      await _authService.signup(
        firstName: firstName,
        lastName: lastName,
        userName: userName,
        password: password,
        phone: phoneNumber,
        dateOfBirth: dateOfBirth,
        province: province,
        district: district,
        occupationCategory: occCategory,
        primaryMobilePlatform: mobilePlatform,
        yearsUsing: years,
      );

      // Auto-login after signup
      final session = await _authService.login(userName, password);
      await _handleLoginSuccess(session);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Login with phone and password via API
  Future<bool> login(String phoneNumber, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final session = await _authService.login(phoneNumber, password);
      await _handleLoginSuccess(session);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Handle successful login — store token and fetch full profile
  Future<void> _handleLoginSuccess(UserSession session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', session.token);
    await prefs.setInt('user_id', session.id);

    // Fetch full user profile
    try {
      _currentUser = await _authService.getMyProfile();
    } catch (_) {
      // Fallback: construct minimal user from session
      _currentUser = User(
        id: session.id,
        roleId: 0,
        firstName: session.fullName.split(' ').first,
        lastName: session.fullName.split(' ').length > 1
            ? session.fullName.split(' ').sublist(1).join(' ')
            : '',
        userName: session.userName,
        phone: session.phone,
        createdDate: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    }

    _isAuthenticated = true;
  }

  /// Login with biometric (local device auth, then validate stored token)
  Future<bool> loginWithBiometric(String phoneNumber) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final biometricService = BiometricService();
      final authenticated = await biometricService.authenticate(
        localizedReason: 'Authenticate to log in',
      );

      if (authenticated) {
        await checkAuthStatus();
        if (_isAuthenticated) {
          _isLoading = false;
          notifyListeners();
          return true;
        } else {
          _errorMessage = 'Session expired. Please log in with your password.';
        }
      } else {
        _errorMessage = 'Biometric authentication failed.';
      }
    } catch (e) {
      _errorMessage = 'Biometric login failed. Please try again.';
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  /// Change password via API
  Future<bool> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.changePassword(
        currentPassword: oldPassword,
        newPassword: newPassword,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  bool get hasBiometricEnabled => _biometricAvailable;

  Future<BiometricStatus> checkBiometricStatus() async {
    final biometricService = BiometricService();
    return await biometricService.checkBiometricStatus();
  }

  /// Logout — revoke token on server and clear local state
  Future<void> logout() async {
    await _authService.logout();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('user_id');

    _currentUser = null;
    _isAuthenticated = false;
    notifyListeners();
  }

  Future<void> refreshCurrentUser() async {
    try {
      _currentUser = await _authService.getMyProfile();
      notifyListeners();
    } catch (_) {
      // Silently ignore — stale data is acceptable here
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  int _mapOccupationToInt(String occupation) {
    const map = {
      'Formal Employment': 0,
      'Self-Employed': 1,
      'Informal Trading': 2,
      'Agriculture': 3,
      'Student': 4,
      'Unemployed': 5,
      'Retired': 6,
      'Other': 7,
    };
    return map[occupation] ?? 0;
  }

  int _mapPlatformToInt(String platform) {
    const map = {
      'EcoCash': 0,
      'OneMoney': 1,
      'InnBucks': 2,
      'Telecash': 3,
      'Other': 4,
    };
    return map[platform] ?? 0;
  }
}
