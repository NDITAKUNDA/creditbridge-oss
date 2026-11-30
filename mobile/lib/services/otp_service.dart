import 'dart:math';

class OtpService {
  // In-memory storage for OTPs (in production, use backend)
  final Map<String, OtpData> _otpStorage = {};

  // Generate a 6-digit OTP
  String generateOtp() {
    final random = Random();
    final otp = (100000 + random.nextInt(900000)).toString();
    return otp;
  }

  // Send OTP for phone verification (mock implementation)
  Future<Map<String, dynamic>> sendPhoneOtp(String phoneNumber) async {
    try {
      // Simulate network delay
      await Future.delayed(const Duration(seconds: 1));

      final otp = generateOtp();
      final expiresAt = DateTime.now().add(const Duration(minutes: 5));

      _otpStorage[phoneNumber] = OtpData(
        otp: otp,
        expiresAt: expiresAt,
        verified: false,
        attempts: 0,
      );

      // In production, send SMS via service like Twilio
      // For demo, we'll print to console
      print('OTP for $phoneNumber: $otp');

      return {
        'success': true,
        'message': 'OTP sent successfully',
        'otp': otp, // Only for demo - remove in production
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Failed to send OTP',
      };
    }
  }

  // Send OTP for email verification (mock implementation)
  Future<Map<String, dynamic>> sendEmailOtp(String email) async {
    try {
      // Simulate network delay
      await Future.delayed(const Duration(seconds: 1));

      final otp = generateOtp();
      final expiresAt = DateTime.now().add(const Duration(minutes: 5));

      _otpStorage[email] = OtpData(
        otp: otp,
        expiresAt: expiresAt,
        verified: false,
        attempts: 0,
      );

      // In production, send email via service like SendGrid
      // For demo, we'll print to console
      print('OTP for $email: $otp');

      return {
        'success': true,
        'message': 'OTP sent to your email',
        'otp': otp, // Only for demo - remove in production
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Failed to send OTP',
      };
    }
  }

  // Verify OTP
  Future<Map<String, dynamic>> verifyOtp(String identifier, String otp) async {
    try {
      // Simulate network delay
      await Future.delayed(const Duration(milliseconds: 500));

      if (!_otpStorage.containsKey(identifier)) {
        return {
          'success': false,
          'message': 'No OTP found. Please request a new one.',
        };
      }

      final otpData = _otpStorage[identifier]!;

      // Check if already verified
      if (otpData.verified) {
        return {
          'success': false,
          'message': 'OTP already used. Please request a new one.',
        };
      }

      // Check expiration
      if (DateTime.now().isAfter(otpData.expiresAt)) {
        return {
          'success': false,
          'message': 'OTP expired. Please request a new one.',
        };
      }

      // Check max attempts
      if (otpData.attempts >= 3) {
        return {
          'success': false,
          'message': 'Too many failed attempts. Please request a new OTP.',
        };
      }

      // Verify OTP
      if (otpData.otp == otp) {
        _otpStorage[identifier] = otpData.copyWith(verified: true);
        return {
          'success': true,
          'message': 'OTP verified successfully',
        };
      } else {
        _otpStorage[identifier] = otpData.copyWith(
          attempts: otpData.attempts + 1,
        );
        return {
          'success': false,
          'message': 'Invalid OTP. ${3 - (otpData.attempts + 1)} attempts remaining.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Verification failed. Please try again.',
      };
    }
  }

  // Check if OTP is verified
  bool isVerified(String identifier) {
    if (!_otpStorage.containsKey(identifier)) return false;
    return _otpStorage[identifier]!.verified;
  }

  // Resend OTP
  Future<Map<String, dynamic>> resendOtp(String identifier, {bool isEmail = false}) async {
    // Remove old OTP
    _otpStorage.remove(identifier);

    // Send new OTP
    if (isEmail) {
      return await sendEmailOtp(identifier);
    } else {
      return await sendPhoneOtp(identifier);
    }
  }

  // Clear OTP data (call after successful registration)
  void clearOtp(String identifier) {
    _otpStorage.remove(identifier);
  }

  // Get remaining time for OTP
  Duration? getRemainingTime(String identifier) {
    if (!_otpStorage.containsKey(identifier)) return null;

    final otpData = _otpStorage[identifier]!;
    final now = DateTime.now();

    if (now.isAfter(otpData.expiresAt)) return null;

    return otpData.expiresAt.difference(now);
  }
}

class OtpData {
  final String otp;
  final DateTime expiresAt;
  final bool verified;
  final int attempts;

  OtpData({
    required this.otp,
    required this.expiresAt,
    required this.verified,
    required this.attempts,
  });

  OtpData copyWith({
    String? otp,
    DateTime? expiresAt,
    bool? verified,
    int? attempts,
  }) {
    return OtpData(
      otp: otp ?? this.otp,
      expiresAt: expiresAt ?? this.expiresAt,
      verified: verified ?? this.verified,
      attempts: attempts ?? this.attempts,
    );
  }
}
