class ApiConstants {
  /// API address, set at build time:
  ///   flutter run --dart-define=API_BASE_URL=http://192.168.1.10:5017
  /// Defaults to the Android emulator's alias for the host machine.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:5017',
  );

  // Auth
  static const String login = '/auth/login';
  static const String logout = '/auth/logout';
  static const String currentUser = '/auth/current-user';
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';
  static const String changePassword = '/auth/change-password';

  // Users
  static const String signup = '/users/signup';
  static const String userMe = '/users/me';
  static const String usersUpdate = '/users/update';
  static String userProfileImage(int userId) => '/users/$userId/profile-image';
  static String userIdDocument(int userId) => '/users/$userId/id-document';
  static String userKycStatus(int userId) => '/users/$userId/kyc-status';

  // Transactions
  static const String transactions = '/transactions/get-all';
  static const String transactionDetail = '/transactions/get-detail';
  static const String transactionCreate = '/transactions/create';
  static const String transactionUpdate = '/transactions/update';
  static const String transactionDelete = '/transactions/delete';
  static const String transactionBulkImport = '/transactions/bulk-import';
  static const String transactionStatistics = '/transactions/statistics';
  static const String transactionCategorized = '/transactions/categorized';

  // Credit Scores
  static const String creditScoreCalculate = '/credit-scores/calculate';
  static String creditScore(int userId) => '/credit-scores/$userId';
  static String creditScoreHistory(int userId) =>
      '/credit-scores/$userId/history';
  static String creditScoreFactors(int userId) =>
      '/credit-scores/$userId/factors';
  static String creditScoreInsights(int userId) =>
      '/credit-scores/$userId/insights';
  static String creditScoreReport(int userId) =>
      '/credit-scores/$userId/report';
  static String creditScoreMlCrossCheck(int userId) =>
      '/credit-scores/$userId/ml-crosscheck';
  static String creditScoreRefresh(int userId) =>
      '/credit-scores/$userId/refresh';

  // Notifications
  static const String notifications = '/notifications';
  static const String notificationsUnreadCount = '/notifications/unread-count';
  static const String notificationsReadAll = '/notifications/read-all';
  static String notificationRead(int id) => '/notifications/$id/read';
  static String notificationDelete(int id) => '/notifications/$id';

  // Consent
  static const String consentGrant = '/consent/grant';
  static const String consentMy = '/consent/my-consents';
  static String consentRevoke(int consentId) => '/consent/$consentId';

  // Credit Applications
  static const String creditApplicationCreate = '/credit-applications/create';
  static const String creditApplications = '/credit-applications/get-all';
  static String creditApplicationsUser(int userId) =>
      '/credit-applications/user/$userId';

  // Lenders
  static const String lenders = '/lenders/get-all';

  // Providers
  static const String providers = '/providers/get-all';

  // Currencies
  static const String currencies = '/currencies/get-all';

  // Health
  static const String health = '/health';
}
