import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/constants/colors.dart';
import '../../core/util/validators.dart';
import '../../providers/auth_provider.dart';
import '../main/home_screen.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  _RegistrationScreenState createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final PageController _pageController = PageController();
  int _currentStep = 0;
  final int _totalSteps = 5;

  // Controllers
  final _fullNameController = TextEditingController();
  final _nationalIdController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // Dropdown values
  DateTime? _selectedDate;
  String? _selectedProvince;
  String? _selectedDistrict;
  String? _selectedOccupation;
  String? _selectedPlatform;
  String? _selectedYears;

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  // Zimbabwe provinces and their districts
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
      case 0: // Personal Info - Required
        return _fullNameController.text.trim().isNotEmpty &&
            // Validators.validateName(_fullNameController.text) == null &&
            // _nationalIdController.text.trim().isNotEmpty &&
            // Validators.validateNationalId(_nationalIdController.text) == null &&
            // _phoneController.text.trim().isNotEmpty &&
            Validators.validatePhoneNumber(_phoneController.text) == null &&
            _selectedDate != null;
      case 1: // Location - Optional
        return true; // Always valid, can skip
      case 2: // Work - Optional
        return true; // Always valid, can skip
      case 3: // Mobile Money - Optional
        return true; // Always valid, can skip
      case 4: // Security - Required
        return _passwordController.text.isNotEmpty &&
            Validators.validatePassword(_passwordController.text) == null &&
            _confirmPasswordController.text.isNotEmpty &&
            Validators.validateConfirmPassword(_confirmPasswordController.text,
                    _passwordController.text) ==
                null;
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
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.dangerRed,
      ),
    );
  }

  Future<void> _handleRegistration() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    // Use default values for optional fields
    final province = _selectedProvince ?? 'Not Specified';
    final district = _selectedDistrict ?? 'Not Specified';
    final occupation = _selectedOccupation ?? 'Not Specified';
    final platform = _selectedPlatform ?? 'Not Specified';
    final years = _selectedYears ?? 'Not Specified';

    final success = await authProvider.register(
      fullName: _fullNameController.text.trim(),
      nationalId: _nationalIdController.text.trim(),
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
          content: Text('Registration successful!'),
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
            // Progress Indicator
            _buildProgressIndicator(),

            // Step Content
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildPersonalInfoStep(),
                  _buildLocationStep(),
                  _buildWorkStep(),
                  _buildMobileMoneyStep(),
                  _buildSecurityStep(),
                ],
              ),
            ),

            // Navigation Buttons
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

  String _getStepTitle() {
    switch (_currentStep) {
      case 0:
        return 'Personal Info';
      case 1:
        return 'Location';
      case 2:
        return 'Work';
      case 3:
        return 'Mobile Money';
      case 4:
        return 'Security';
      default:
        return '';
    }
  }

  Widget _buildPersonalInfoStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Tell us about yourself',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'We need this information to create your account',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textGray,
                  ),
            ),
            const SizedBox(height: 32),
            TextFormField(
              controller: _fullNameController,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                hintText: 'John Doe',
                prefixIcon: Icon(Icons.person),
              ),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nationalIdController,
              decoration: const InputDecoration(
                labelText: 'National ID Number',
                hintText: '00-000000X00',
                prefixIcon: Icon(Icons.badge),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'Phone Number',
                hintText: '0771234567',
                prefixIcon: Icon(Icons.phone),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: _selectDate,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Date of Birth',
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

  Widget _buildLocationStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Where are you located?',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                'Optional - ',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.infoBlue,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              Expanded(
                child: Text(
                  'You can skip this step',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textGray,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          DropdownButtonFormField<String>(
            initialValue: _selectedProvince,
            decoration: const InputDecoration(
              labelText: 'Province',
              hintText: 'Select your province',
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
            initialValue: _selectedDistrict,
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
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.infoBlue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.infoBlue.withOpacity(0.3),
              ),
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
                    'Providing location helps us serve you better, but it\'s not required',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.infoBlue,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWorkStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'What do you do?',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                'Optional - ',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.infoBlue,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              Expanded(
                child: Text(
                  'This helps us understand your income',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textGray,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          DropdownButtonFormField<String>(
            initialValue: _selectedOccupation,
            decoration: const InputDecoration(
              labelText: 'Occupation',
              hintText: 'Select your occupation',
              prefixIcon: Icon(Icons.work),
            ),
            items: [
              'Formal Employment',
              'Informal Trader',
              'Gig Worker',
              'Small Business Owner',
              'Farmer',
              'Student',
              'Unemployed',
              'Retired',
              'Other',
            ].map((occupation) {
              return DropdownMenuItem(
                value: occupation,
                child: Text(occupation),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                _selectedOccupation = value;
              });
            },
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.successGreen.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.successGreen.withOpacity(0.3),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  color: AppColors.successGreen,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'We support both formal and informal sectors equally',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.successGreen,
                        ),
                  ),
                ),
              ],
            ),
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
          Text(
            'Mobile Money Usage',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                'Optional - ',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.infoBlue,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              Expanded(
                child: Text(
                  'Helps build your credit profile',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textGray,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          DropdownButtonFormField<String>(
            initialValue: _selectedPlatform,
            decoration: const InputDecoration(
              labelText: 'Primary Mobile Money Platform',
              hintText: 'Select platform',
              prefixIcon: Icon(Icons.payment),
            ),
            items: [
              'EcoCash',
              'OneMoney',
              'InnBucks',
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
            initialValue: _selectedYears,
            decoration: const InputDecoration(
              labelText: 'How long have you used mobile money?',
              hintText: 'Select duration',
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
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.infoBlue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.infoBlue.withOpacity(0.3),
              ),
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
                    'Your mobile money transactions can help build your credit score',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.infoBlue,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Secure your account',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Create a strong password to protect your information',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textGray,
                ),
          ),
          const SizedBox(height: 32),
          TextFormField(
            controller: _passwordController,
            decoration: InputDecoration(
              labelText: 'Password',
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
              labelText: 'Confirm Password',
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
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.warningOrange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.warningOrange.withOpacity(0.3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.security,
                      color: AppColors.warningOrange,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Password Requirements',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.warningOrange,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _buildPasswordRequirement('At least 8 characters'),
                _buildPasswordRequirement('Contains uppercase letter'),
                _buildPasswordRequirement('Contains lowercase letter'),
                _buildPasswordRequirement('Contains number'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordRequirement(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(
            Icons.check_circle,
            size: 16,
            color: AppColors.warningOrange.withOpacity(0.7),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.warningOrange,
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
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Consumer<AuthProvider>(
        builder: (context, authProvider, _) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primaryBlue,
                        AppColors.primaryBlue.withOpacity(0.85)
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryBlue.withOpacity(0.24),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: authProvider.isLoading ? null : _nextStep,
                    child: authProvider.isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _currentStep == _totalSteps - 1
                                    ? Icons.check_circle_outline
                                    : Icons.arrow_forward,
                                color: Colors.white,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                _currentStep == _totalSteps - 1
                                    ? 'Create Account'
                                    : 'Continue',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.4,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
              if (_currentStep > 1 && _currentStep < _totalSteps - 1)
                TextButton(
                  onPressed: authProvider.isLoading
                      ? null
                      : () {
                          // Skip optional steps
                          setState(() {
                            _currentStep = _totalSteps - 1;
                          });
                          _pageController.jumpToPage(_currentStep);
                        },
                  child: const Text('Skip to Security'),
                ),
              if (_currentStep == 0)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Already have an account? ',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          'Login',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
