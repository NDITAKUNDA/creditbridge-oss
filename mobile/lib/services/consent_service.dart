import 'package:uuid/uuid.dart';
import '../models/consent.dart';
import 'database_service.dart';

class ConsentService {
  final DatabaseService _db = DatabaseService();

  // Consent types
  static const String dataProcessing = 'DATA_PROCESSING';
  static const String smsAccess = 'SMS_ACCESS';
  static const String mobileMoneyData = 'MOBILE_MONEY_DATA';
  static const String creditScoring = 'CREDIT_SCORING';
  static const String termsOfService = 'TERMS_OF_SERVICE';
  static const String privacyPolicy = 'PRIVACY_POLICY';

  // Create a new consent
  Future<Map<String, dynamic>> createConsent({
    required String userId,
    required String consentType,
    required String consentText,
    required bool granted,
    String? ipAddress,
  }) async {
    try {
      final now = DateTime.now();
      final consent = Consent(
        id: const Uuid().v4(),
        userId: userId,
        consentType: consentType,
        consentText: consentText,
        granted: granted,
        grantedAt: granted ? now : null,
        revokedAt: null,
        ipAddress: ipAddress,
        createdAt: now,
        updatedAt: now,
      );

      await _db.insert('consents', consent.toJson());

      return {
        'success': true,
        'consent': consent,
        'message': 'Consent recorded successfully',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Failed to record consent',
      };
    }
  }

  // Get all consents for a user
  Future<List<Consent>> getUserConsents(String userId) async {
    try {
      final results = await _db.query(
        'consents',
        where: 'user_id = ?',
        whereArgs: [userId],
        orderBy: 'created_at DESC',
      );

      return results.map((json) => Consent.fromJson(json)).toList();
    } catch (e) {
      return [];
    }
  }

  // Get specific consent by type
  Future<Consent?> getConsentByType(String userId, String consentType) async {
    try {
      final results = await _db.query(
        'consents',
        where: 'user_id = ? AND consent_type = ?',
        whereArgs: [userId, consentType],
        orderBy: 'created_at DESC',
        limit: 1,
      );

      if (results.isEmpty) return null;
      return Consent.fromJson(results.first);
    } catch (e) {
      return null;
    }
  }

  // Check if user has granted a specific consent
  Future<bool> hasConsent(String userId, String consentType) async {
    final consent = await getConsentByType(userId, consentType);
    return consent?.isActive ?? false;
  }

  // Revoke a consent
  Future<Map<String, dynamic>> revokeConsent({
    required String userId,
    required String consentType,
  }) async {
    try {
      final consent = await getConsentByType(userId, consentType);

      if (consent == null) {
        return {
          'success': false,
          'message': 'Consent not found',
        };
      }

      if (!consent.granted) {
        return {
          'success': false,
          'message': 'Consent was not granted',
        };
      }

      await _db.update(
        'consents',
        {
          'granted': 0,
          'revoked_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [consent.id],
      );

      return {
        'success': true,
        'message': 'Consent revoked successfully',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Failed to revoke consent',
      };
    }
  }

  // Update/renew a consent
  Future<Map<String, dynamic>> updateConsent({
    required String userId,
    required String consentType,
    required bool granted,
    String? ipAddress,
  }) async {
    try {
      final existingConsent = await getConsentByType(userId, consentType);

      if (existingConsent == null) {
        return {
          'success': false,
          'message': 'Consent not found',
        };
      }

      final now = DateTime.now();

      await _db.update(
        'consents',
        {
          'granted': granted ? 1 : 0,
          'granted_at': granted ? now.toIso8601String() : null,
          'revoked_at': granted ? null : now.toIso8601String(),
          'ip_address': ipAddress,
          'updated_at': now.toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [existingConsent.id],
      );

      return {
        'success': true,
        'message': 'Consent updated successfully',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Failed to update consent',
      };
    }
  }

  // Get consent status summary for user
  Future<Map<String, bool>> getConsentSummary(String userId) async {
    try {
      final consents = await getUserConsents(userId);
      final summary = <String, bool>{};

      for (var consentType in [
        dataProcessing,
        smsAccess,
        mobileMoneyData,
        creditScoring,
        termsOfService,
        privacyPolicy,
      ]) {
        final consent = consents.firstWhere(
          (c) => c.consentType == consentType,
          orElse: () => Consent(
            id: '',
            userId: userId,
            consentType: consentType,
            consentText: '',
            granted: false,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        );
        summary[consentType] = consent.isActive;
      }

      return summary;
    } catch (e) {
      return {};
    }
  }

  // Check if user has all required consents
  Future<bool> hasAllRequiredConsents(String userId) async {
    final summary = await getConsentSummary(userId);

    // Required consents for app functionality
    final requiredConsents = [
      dataProcessing,
      termsOfService,
      privacyPolicy,
    ];

    for (var consentType in requiredConsents) {
      if (summary[consentType] != true) {
        return false;
      }
    }

    return true;
  }

  // Get consent text for each type
  static String getConsentText(String consentType) {
    switch (consentType) {
      case dataProcessing:
        return 'I consent to CreditBridge processing my personal data for the purpose of alternative credit scoring and financial inclusion services.';

      case smsAccess:
        return 'I grant CreditBridge permission to access my SMS messages to read mobile money transaction data for credit scoring purposes. This data will be used solely to build my credit profile.';

      case mobileMoneyData:
        return 'I consent to CreditBridge accessing and analyzing my mobile money transaction history from selected providers (EcoCash, OneMoney, InnBucks) to calculate my credit score.';

      case creditScoring:
        return 'I consent to CreditBridge calculating and maintaining a credit score based on my mobile money transactions, demographic information, and other data I provide.';

      case termsOfService:
        return 'I have read and agree to the CreditBridge Terms of Service, including all rights and responsibilities outlined therein.';

      case privacyPolicy:
        return 'I have read and agree to the CreditBridge Privacy Policy and understand how my data will be collected, used, and protected.';

      default:
        return '';
    }
  }

  // Get consent title for display
  static String getConsentTitle(String consentType) {
    switch (consentType) {
      case dataProcessing:
        return 'Data Processing Consent';
      case smsAccess:
        return 'SMS Access Permission';
      case mobileMoneyData:
        return 'Mobile Money Data Access';
      case creditScoring:
        return 'Credit Scoring Consent';
      case termsOfService:
        return 'Terms of Service';
      case privacyPolicy:
        return 'Privacy Policy';
      default:
        return 'Consent';
    }
  }

  // Get consent description
  static String getConsentDescription(String consentType) {
    switch (consentType) {
      case dataProcessing:
        return 'Allow us to process your personal information';
      case smsAccess:
        return 'Read SMS messages for mobile money transactions';
      case mobileMoneyData:
        return 'Access your mobile money transaction history';
      case creditScoring:
        return 'Calculate and maintain your credit score';
      case termsOfService:
        return 'Accept our terms and conditions';
      case privacyPolicy:
        return 'Accept our privacy policy';
      default:
        return '';
    }
  }

  // Check if consent is required
  static bool isRequired(String consentType) {
    return [
      dataProcessing,
      termsOfService,
      privacyPolicy,
    ].contains(consentType);
  }
}
