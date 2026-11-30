import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/constants/colors.dart';
import '../../core/util/validators.dart';
import '../../providers/auth_provider.dart';
import 'otp_verification_screen.dart';
import 'consent_screen.dart';
import '../main/home_screen.dart';

class EnhancedRegistrationScreen extends StatefulWidget {
  const EnhancedRegistrationScreen({super.key});

  @override
  State<EnhancedRegistrationScreen> createState() =>
      _EnhancedRegistrationScreenState();
}

class _EnhancedRegistrationScreenState
    extends State<EnhancedRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final PageController _pageController = PageController();
  int _currentStep = 0;
  final int _totalSteps = 6;

  // Controllers
  final _fullNameController = TextEditingController();
  final _nationalIdController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // Verification status
  bool _phoneVerified = false;
  bool _emailVerified = false;
  String? _userId; // Temporary user ID for consents

  // Form data
  DateTime? _selectedDate;
  String? _selectedProvince;
  String? _selectedDistrict;
  String? _selectedOccupation;
  String? _selectedPlatform;
  String? _selectedYears;

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  final Map<String, List<String>> _provincesDistricts = {
    'Harare': ['Harare', 'Chitungwiza', 'Epworth'],
    'Bulawayo': ['Bulawayo'],
    'Manicaland': ['Mutare', 'Rusape', 'Chipinge', 'Nyanga'],
    'Mashonaland Central': ['Bindura', 'Guruve', 'Mbire', 'Shamva'],
    'Mashonaland East': ['Marondera', 'Murehwa', 'Mutoko', 'Wedza'],
    'Mashonaland West': ['Chinhoyi', 'Kariba', 'Makonde', 'Zvimba'],
    'Masvingo': ['Masvingo', 'Chiredzi', 'Bikita', 'Gutu'],
    'Matabeleland North': ['Hwange', 'Binga', 'Lupane', 'Victoria Falls'],
    'Matabeleland South': ['Gwanda', 'Beitbridge', 'Bulilima', 'Insiza'],
    'Midlands': ['Gweru', 'Kwekwe', 'Gokwe', 'Shurugwi'],
  };

  List<String> get _districts {
    if (_selectedProvince == null) return [];
    return _provincesDistricts[_selectedProvince!] ?? [];
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _nationalIdController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1924),
      lastDate: DateTime.now().subtract(const Duration(days: 365 * 18)),
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  bool _validateCurrentStep() {
    switch (_currentStep) {
      case 0: // Basic Info
        return _fullNameController.text.trim().isNotEmpty &&
            _phoneController.text.trim().isNotEmpty &&
            Validators.validatePhoneNumber(_phoneController.text) == null &&
            _selectedDate != null;

      case 1: // Phone Verification
        return _phoneVerified;

      case 2: // Email & Password
        final hasEmail = _emailController.text.trim().isNotEmpty;
        final hasPassword = _passwordController.text.isNotEmpty &&
            Validators.validatePassword(_passwordController.text) == null &&
            _confirmPasswordController.text.isNotEmpty &&
            Validators.validateConfirmPassword(_confirmPasswordController.text,
                    _passwordController.text) ==
                null;

        // Email is optional, but if provided must be verified
        if (hasEmail) {
          return _emailVerified && hasPassword;
        }
        return hasPassword;

      case 3: // Location
        return true; // Optional

      case 4: // Mobile Money
        return true; // Optional

      case 5: // Consent
        return true; // Will be validated in consent screen

      default:
        return false;
    }
  }

  void _nextStep() {
    if (_validateCurrentStep()) {
      if (_currentStep < _totalSteps - 1) {
        setState(() {
          _currentStep++;
        });
        _pageController.animateToPage(
          _currentStep,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      } else {
        _handleRegistration();
      }
    } else {
      _showValidationError();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
      });
      _pageController.animateToPage(
        _currentStep,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _showValidationError() {
    String message = 'Please complete all required fields';

    if (_currentStep == 0 && _selectedDate == null) {
      message = 'Please select your date of birth';
    } else if (_currentStep == 1 && !_phoneVerified) {
      message = 'Please verify your phone number';
    } else if (_currentStep == 2) {
      if (_emailController.text.isNotEmpty && !_emailVerified) {
        message = 'Please verify your email address';
      } else {
        message = 'Please create a valid password';
      }
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.dangerRed,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Future<void> _verifyPhone() async {
    final phone = _phoneController.text.trim();

    if (Validators.validatePhoneNumber(phone) != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid phone number'),
          backgroundColor: AppColors.dangerRed,
        ),
      );
      return;
    }

    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => OtpVerificationScreen(
          identifier: phone,
          isEmail: false,
          displayText: phone,
        ),
      ),
    );

    if (result == true) {
      setState(() {
        _phoneVerified = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Phone number verified successfully'),
          backgroundColor: AppColors.successGreen,
        ),
      );

      // Auto-proceed to next step
      _nextStep();
    }
  }

  Future<void> _verifyEmail() async {
    final email = _emailController.text.trim();

    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your email address'),
          backgroundColor: AppColors.dangerRed,
        ),
      );
      return;
    }

    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => OtpVerificationScreen(
          identifier: email,
          isEmail: true,
          displayText: email,
        ),
      ),
    );

    if (result == true) {
      setState(() {
        _emailVerified = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Email verified successfully'),
          backgroundColor: AppColors.successGreen,
        ),
      );
    }
  }

  Future<void> _handleRegistration() async {
    // First, navigate to consent screen
    // Generate temporary user ID for consent tracking
    _userId = DateTime.now().millisecondsSinceEpoch.toString();

    final consentGranted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ConsentScreen(userId: _userId!),
      ),
    );

    if (consentGranted != true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You must accept required consents to continue'),
          backgroundColor: AppColors.dangerRed,
        ),
      );
      return;
    }

    // Proceed with registration
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    final province = _selectedProvince ?? 'Not Specified';
    final district = _selectedDistrict ?? 'Not Specified';
    final occupation = _selectedOccupation ?? 'Not Specified';
    final platform = _selectedPlatform ?? 'Not Specified';
    final years = _selectedYears ?? 'Not Specified';

    final success = await authProvider.register(
      fullName: _fullNameController.text.trim(),
      nationalId: _nationalIdController.text.trim().isEmpty
          ? 'TEMP-${DateTime.now().millisecondsSinceEpoch}'
          : _nationalIdController.text.trim(),
      phoneNumber: _phoneController.text.trim(),
      dateOfBirth: _selectedDate!,
      province: province,
      district: district,
      occupationCategory: occupation,
      primaryMobileMoneyPlatform: platform,
      yearsUsingMobileMoney: years,
      password: _passwordController.text,
    );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registration successful! Welcome to CreditBridge'),
          backgroundColor: AppColors.successGreen,
        ),
      );

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
        (route) => false,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(authProvider.errorMessage ?? 'Registration failed'),
          backgroundColor: AppColors.dangerRed,
        ),
      );
    }
  }

  String _getStepTitle() {
    switch (_currentStep) {
      case 0:
        return 'Basic Info';
      case 1:
        return 'Verify Phone';
      case 2:
        return 'Email & Password';
      case 3:
        return 'Location';
      case 4:
        return 'Mobile Money';
      case 5:
        return 'Consent';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: _currentStep > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: AppColors.textDark),
                onPressed: _previousStep,
              )
            : IconButton(
                icon: const Icon(Icons.close, color: AppColors.textDark),
                onPressed: () => Navigator.pop(context),
              ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildProgressIndicator(),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildBasicInfoStep(),
                  _buildPhoneVerificationStep(),
                  _buildEmailPasswordStep(),
                  _buildLocationStep(),
                  _buildMobileMoneyStep(),
                  _buildConsentInfoStep(),
                ],
              ),
            ),
            _buildNavigationButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        children: [
          Row(
            children: List.generate(_totalSteps, (index) {
              return Expanded(
                child: Container(
                  height: 4,
                  margin: EdgeInsets.only(
                    right: index < _totalSteps - 1 ? 8 : 0,
                  ),
                  decoration: BoxDecoration(
                    color: index <= _currentStep
                        ? AppColors.primaryBlue
                        : AppColors.borderGray,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Step ${_currentStep + 1} of $_totalSteps',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textGray,
                      fontWeight: FontWeight.w500,
                    ),
              ),
              Text(
                _getStepTitle(),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.primaryBlue,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBasicInfoStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.person_outline,
              size: 64,
              color: AppColors.primaryBlue,
            ),
            const SizedBox(height: 24),
            Text(
              'Tell us about yourself',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'We need this information to create your account',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textGray,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            TextFormField(
              controller: _fullNameController,
              decoration: const InputDecoration(
                labelText: 'Full Name *',
                hintText: 'John Doe',
                prefixIcon: Icon(Icons.person),
              ),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nationalIdController,
              decoration: const InputDecoration(
                labelText: 'National ID Number (Optional)',
                hintText: '00-000000X00',
                prefixIcon: Icon(Icons.badge),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'Phone Number *',
                hintText: '0771234567',
                prefixIcon: Icon(Icons.phone),
              ),
              keyboardType: TextInputType.phone,
              enabled: !_phoneVerified,
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: _selectDate,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Date of Birth *',
                  prefixIcon: Icon(Icons.calendar_today),
                ),
                child: Text(
                  _selectedDate != null
                      ? DateFormat('dd MMM yyyy').format(_selectedDate!)
                      : 'Select your date of birth',
                  style: _selectedDate != null
                      ? Theme.of(context).textTheme.bodyLarge
                      : Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textGray,
                          ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhoneVerificationStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(
            Icons.phonelink_lock_outlined,
            size: 64,
            color: AppColors.primaryBlue,
          ),
          const SizedBox(height: 24),
          Text(
            'Verify your phone number',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'We\'ll send a verification code to\n${_phoneController.text}',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textGray,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 48),
          if (_phoneVerified)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.successGreen.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.successGreen.withValues(alpha: 0.3),
                  width: 2,
                ),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    size: 64,
                    color: AppColors.successGreen,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Phone Number Verified',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.successGreen,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
            )
          else
            SizedBox(
              height: 56,
              child: ElevatedButton.icon(
                onPressed: _verifyPhone,
                icon: const Icon(Icons.send_outlined),
                label: const Text('Send Verification Code'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmailPasswordStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(
            Icons.lock_outline,
            size: 64,
            color: AppColors.primaryBlue,
          ),
          const SizedBox(height: 24),
          Text(
            'Secure your account',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Create a strong password and optionally add your email',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textGray,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          TextFormField(
            controller: _emailController,
            decoration: InputDecoration(
              labelText: 'Email (Optional)',
              hintText: 'your@email.com',
              prefixIcon: const Icon(Icons.email_outlined),
              suffixIcon: _emailController.text.isNotEmpty
                  ? (_emailVerified
                      ? const Icon(Icons.check_circle, color: AppColors.successGreen)
                      : IconButton(
                          icon: const Icon(Icons.verified_outlined),
                          onPressed: _verifyEmail,
                        ))
                  : null,
            ),
            keyboardType: TextInputType.emailAddress,
            enabled: !_emailVerified,
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _passwordController,
            decoration: InputDecoration(
              labelText: 'Password *',
              hintText: 'Minimum 8 characters',
              prefixIcon: const Icon(Icons.lock),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                ),
                onPressed: () {
                  setState(() {
                    _obscurePassword = !_obscurePassword;
                  });
                },
              ),
            ),
            obscureText: _obscurePassword,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _confirmPasswordController,
            decoration: InputDecoration(
              labelText: 'Confirm Password *',
              hintText: 'Re-enter your password',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirmPassword
                      ? Icons.visibility_off
                      : Icons.visibility,
                ),
                onPressed: () {
                  setState(() {
                    _obscureConfirmPassword = !_obscureConfirmPassword;
                  });
                },
              ),
            ),
            obscureText: _obscureConfirmPassword,
          ),
        ],
      ),
    );
  }

  Widget _buildLocationStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(
            Icons.location_on_outlined,
            size: 64,
            color: AppColors.successGreen,
          ),
          const SizedBox(height: 24),
          Text(
            'Where are you located?',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Optional - This helps us serve you better',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textGray,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          DropdownButtonFormField<String>(
            value: _selectedProvince,
            decoration: const InputDecoration(
              labelText: 'Province',
              prefixIcon: Icon(Icons.location_city),
            ),
            items: _provincesDistricts.keys.map((province) {
              return DropdownMenuItem(
                value: province,
                child: Text(province),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                _selectedProvince = value;
                _selectedDistrict = null;
              });
            },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _selectedDistrict,
            decoration: InputDecoration(
              labelText: 'District',
              hintText: _selectedProvince == null
                  ? 'Select province first'
                  : 'Select your district',
              prefixIcon: const Icon(Icons.location_on),
            ),
            items: _districts.map((district) {
              return DropdownMenuItem(
                value: district,
                child: Text(district),
              );
            }).toList(),
            onChanged: _selectedProvince == null
                ? null
                : (value) {
                    setState(() {
                      _selectedDistrict = value;
                    });
                  },
          ),
        ],
      ),
    );
  }

  Widget _buildMobileMoneyStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(
            Icons.account_balance_wallet_outlined,
            size: 64,
            color: AppColors.warningOrange,
          ),
          const SizedBox(height: 24),
          Text(
            'Mobile Money Usage',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Optional - Helps build your credit profile',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textGray,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          DropdownButtonFormField<String>(
            value: _selectedPlatform,
            decoration: const InputDecoration(
              labelText: 'Primary Mobile Money Platform',
              prefixIcon: Icon(Icons.payment),
            ),
            items: [
              'EcoCash',
              'OneMoney',
              'InnBucks',
              'Telecash',
              'Other',
              'Don\'t use mobile money',
            ].map((platform) {
              return DropdownMenuItem(
                value: platform,
                child: Text(platform),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                _selectedPlatform = value;
              });
            },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _selectedYears,
            decoration: const InputDecoration(
              labelText: 'How long have you used mobile money?',
              prefixIcon: Icon(Icons.history),
            ),
            items: [
              'Less than 1 year',
              '1-2 years',
              '3-5 years',
              '6-10 years',
              'More than 10 years',
            ].map((years) {
              return DropdownMenuItem(
                value: years,
                child: Text(years),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                _selectedYears = value;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildConsentInfoStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(
            Icons.shield_outlined,
            size: 64,
            color: AppColors.infoBlue,
          ),
          const SizedBox(height: 24),
          Text(
            'Privacy & Permissions',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Review and accept our privacy policy and data usage terms',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textGray,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          _buildInfoCard(
            icon: Icons.lock_outline,
            title: 'Your Data is Secure',
            description:
                'We use industry-standard encryption to protect your information.',
          ),
          const SizedBox(height: 16),
          _buildInfoCard(
            icon: Icons.visibility_outlined,
            title: 'Full Transparency',
            description:
                'You\'ll see exactly what data we collect and how we use it.',
          ),
          const SizedBox(height: 16),
          _buildInfoCard(
            icon: Icons.toggle_on_outlined,
            title: 'You\'re in Control',
            description:
                'Change permissions anytime from your account settings.',
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.borderGray.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.infoBlue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: AppColors.infoBlue,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textGray,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationButtons() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Consumer<AuthProvider>(
        builder: (context, authProvider, _) {
          return SizedBox(
            width: double.infinity,
            height: 56,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    AppColors.primaryBlue,
                    AppColors.primaryDark,
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryBlue.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: authProvider.isLoading ? null : _nextStep,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: authProvider.isLoading
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _currentStep == _totalSteps - 1
                                ? 'Complete Registration'
                                : 'Continue',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ],
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}
