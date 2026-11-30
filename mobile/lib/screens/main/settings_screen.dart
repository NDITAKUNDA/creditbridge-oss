import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/constants/colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/alert_provider.dart';
import '../../services/user_api_service.dart';
import '../auth/login_screen.dart';
import '../profile/profile_screen.dart';
import 'alerts_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _biometricsEnabled = false;

  // Permission states
  bool _smsPermissionGranted = false;
  bool _storagePermissionGranted = false;
  bool _cameraPermissionGranted = false;

  // Profile image
  final UserApiService _userService = UserApiService();
  Uint8List? _profileImageBytes;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
    _loadProfilePhoto();
  }

  Future<void> _loadProfilePhoto() async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;
    try {
      final bytes = await _userService.getProfileImageBytes(user.id);
      if (mounted) setState(() => _profileImageBytes = bytes);
    } catch (_) {
      // No photo uploaded yet — placeholder will show
    }
  }

  Future<void> _checkPermissions() async {
    final smsStatus = await Permission.sms.status;
    final storageStatus = await Permission.storage.status;
    final cameraStatus = await Permission.camera.status;

    setState(() {
      _smsPermissionGranted = smsStatus.isGranted;
      _storagePermissionGranted = storageStatus.isGranted;
      _cameraPermissionGranted = cameraStatus.isGranted;
    });
  }

  Future<void> _requestPermission(Permission permission, String name) async {
    final status = await permission.request();

    if (status.isGranted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$name permission granted'),
          backgroundColor: AppColors.successGreen,
        ),
      );
      _checkPermissions();
    } else if (status.isPermanentlyDenied) {
      if (!mounted) return;
      _showPermissionDialog(name);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$name permission denied'),
          backgroundColor: AppColors.dangerRed,
        ),
      );
    }
  }

  void _showPermissionDialog(String permissionName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$permissionName Permission'),
        content: const Text(
          'This permission is required for full app functionality. Please enable it in your device settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  void _showChangePasswordDialog() {
    final oldPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change Password'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: oldPasswordController,
                decoration: const InputDecoration(
                  labelText: 'Current Password',
                  prefixIcon: Icon(Icons.lock_outline),
                ),
                obscureText: true,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your current password';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: newPasswordController,
                decoration: const InputDecoration(
                  labelText: 'New Password',
                  prefixIcon: Icon(Icons.lock),
                ),
                obscureText: true,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a new password';
                  }
                  if (value.length < 8) {
                    return 'Password must be at least 8 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: confirmPasswordController,
                decoration: const InputDecoration(
                  labelText: 'Confirm New Password',
                  prefixIcon: Icon(Icons.lock),
                ),
                obscureText: true,
                validator: (value) {
                  if (value != newPasswordController.text) {
                    return 'Passwords do not match';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                final authProvider =
                    Provider.of<AuthProvider>(context, listen: false);
                final success = await authProvider.changePassword(
                  oldPassword: oldPasswordController.text,
                  newPassword: newPasswordController.text,
                );
                if (!context.mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success
                        ? 'Password changed successfully!'
                        : authProvider.errorMessage ?? 'Failed to change password'),
                    backgroundColor:
                        success ? AppColors.successGreen : AppColors.dangerRed,
                  ),
                );
              }
            },
            child: const Text('Change Password'),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account'),
        content: const Text(
          'Are you sure you want to delete your account? This action cannot be undone and all your data will be permanently deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // TODO: Implement account deletion
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Account deletion requested'),
                  backgroundColor: AppColors.dangerRed,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.dangerRed,
            ),
            child: const Text('Delete Account'),
          ),
        ],
      ),
    );
  }

  void _showAlertThresholdsDialog(BuildContext context, AlertProvider alertProvider) {
    double balanceThreshold = alertProvider.settings.lowBalanceThreshold;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Alert Thresholds'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Low Balance Alert',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                'Alert when balance drops below \$${balanceThreshold.toStringAsFixed(0)}',
                style: const TextStyle(fontSize: 13, color: AppColors.textGray),
              ),
              const SizedBox(height: 8),
              Slider(
                value: balanceThreshold,
                min: 10,
                max: 500,
                divisions: 49,
                label: '\$${balanceThreshold.toStringAsFixed(0)}',
                onChanged: (value) {
                  setDialogState(() {
                    balanceThreshold = value;
                  });
                },
              ),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('\$10', style: TextStyle(fontSize: 12)),
                  Text('\$500', style: TextStyle(fontSize: 12)),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                alertProvider.setLowBalanceThreshold(balanceThreshold);
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Alert thresholds updated'),
                    backgroundColor: AppColors.successGreen,
                  ),
                );
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back,
              color: isDark ? AppColors.darkTextPrimary : AppColors.textDark),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Settings',
          style: TextStyle(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textDark,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Profile Section
          Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                );
                // Reload photo in case it was changed on the profile screen
                _loadProfilePhoto();
              },
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Stack(
                      children: [
                        _profileImageBytes != null
                            ? CircleAvatar(
                                radius: 30,
                                backgroundImage:
                                    MemoryImage(_profileImageBytes!),
                              )
                            : CircleAvatar(
                                radius: 30,
                                backgroundColor: AppColors.primaryBlue,
                                child: Text(
                                  user?.fullName
                                          .substring(0, 1)
                                          .toUpperCase() ??
                                      'U',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                        // KYC badge
                        if (user?.isKycVerified == true)
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 16,
                              height: 16,
                              decoration: const BoxDecoration(
                                color: AppColors.successGreen,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.check,
                                  color: Colors.white, size: 11),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.fullName ?? 'User',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            user?.phone ?? 'Not available',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: AppColors.textGray),
                          ),
                          const SizedBox(height: 4),
                          // KYC status chip
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: _kycColor(user?.kycStatus ?? 0)
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'KYC: ${user?.kycLabel ?? 'Unverified'}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: _kycColor(user?.kycStatus ?? 0),
                              ),
                            ),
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
          ),

          const SizedBox(height: 24),

          // Appearance Section
          _buildSectionHeader('Appearance'),
          Consumer<ThemeProvider>(
            builder: (context, themeProvider, child) {
              return Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text('Dark Mode'),
                      subtitle: Text(
                        themeProvider.isSystemMode
                            ? 'Following system theme'
                            : themeProvider.isDarkMode
                                ? 'Dark theme enabled'
                                : 'Light theme enabled',
                      ),
                      value: themeProvider.isDarkMode,
                      onChanged: (value) {
                        themeProvider.setThemeMode(
                          value ? ThemeMode.dark : ThemeMode.light,
                        );
                      },
                      secondary: Icon(
                        themeProvider.isDarkMode
                            ? Icons.dark_mode
                            : Icons.light_mode,
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.settings_suggest),
                      title: const Text('Use System Theme'),
                      subtitle: const Text('Match device appearance'),
                      trailing: themeProvider.isSystemMode
                          ? const Icon(Icons.check_circle,
                              color: AppColors.successGreen)
                          : null,
                      onTap: () {
                        themeProvider.useSystemTheme();
                      },
                    ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 24),

          // Account Section
          _buildSectionHeader('Account'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.badge, color: AppColors.primaryBlue),
                  title: const Text('Profile & ID Verification'),
                  subtitle: Text(
                    'Photo, identity documents — KYC: ${user?.kycLabel ?? 'Unverified'}',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const ProfileScreen()),
                    );
                    _loadProfilePhoto();
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.lock, color: AppColors.primaryBlue),
                  title: const Text('Change Password'),
                  subtitle: const Text('Update your account password'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: _showChangePasswordDialog,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.phone, color: AppColors.primaryBlue),
                  title: const Text('Phone Number'),
                  subtitle: Text(user?.phone ?? 'Not available'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Phone update coming soon'),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.email, color: AppColors.primaryBlue),
                  title: const Text('Email Address'),
                  subtitle: const Text('Add your email (optional)'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Email setup coming soon'),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Notifications Section
          _buildSectionHeader('Notifications'),
          Consumer<AlertProvider>(
            builder: (context, alertProvider, child) {
              final settings = alertProvider.settings;
              return Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: Stack(
                        children: [
                          const Icon(Icons.notifications, color: AppColors.primaryBlue),
                          if (alertProvider.hasUnread)
                            Positioned(
                              right: 0,
                              top: 0,
                              child: Container(
                                width: 10,
                                height: 10,
                                decoration: const BoxDecoration(
                                  color: AppColors.dangerRed,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                        ],
                      ),
                      title: const Text('View Notifications'),
                      subtitle: Text(
                        alertProvider.hasUnread
                            ? '${alertProvider.unreadCount} unread'
                            : 'No new notifications',
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AlertsScreen(),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      title: const Text('Low Balance Alerts'),
                      subtitle: Text(
                        'Alert when below \$${settings.lowBalanceThreshold.toStringAsFixed(0)}',
                      ),
                      value: settings.lowBalanceEnabled,
                      onChanged: (value) {
                        alertProvider.toggleLowBalanceAlerts(value);
                      },
                      secondary: const Icon(Icons.account_balance_wallet),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      title: const Text('Score Change Alerts'),
                      subtitle: Text(
                        'Alert on ${settings.scoreChangeThreshold}+ point changes',
                      ),
                      value: settings.scoreChangeEnabled,
                      onChanged: (value) {
                        alertProvider.toggleScoreChangeAlerts(value);
                      },
                      secondary: const Icon(Icons.trending_up),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.tune, color: AppColors.primaryBlue),
                      title: const Text('Alert Thresholds'),
                      subtitle: const Text('Customize alert settings'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () => _showAlertThresholdsDialog(context, alertProvider),
                    ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 24),

          // Security Section
          _buildSectionHeader('Security'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Biometric Login'),
                  subtitle: const Text('Use fingerprint or face ID'),
                  value: _biometricsEnabled,
                  onChanged: (value) {
                    setState(() {
                      _biometricsEnabled = value;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(value
                            ? 'Biometrics enabled (coming soon)'
                            : 'Biometrics disabled'),
                      ),
                    );
                  },
                  secondary: const Icon(Icons.fingerprint),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Permissions Section
          _buildSectionHeader('App Permissions'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.sms,
                    color: _smsPermissionGranted
                        ? AppColors.successGreen
                        : AppColors.textGray,
                  ),
                  title: const Text('SMS Access'),
                  subtitle: Text(
                    _smsPermissionGranted
                        ? 'Granted - Used to parse transaction SMS'
                        : 'Not granted - Tap to enable',
                  ),
                  trailing: _smsPermissionGranted
                      ? const Icon(Icons.check_circle,
                          color: AppColors.successGreen)
                      : const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: _smsPermissionGranted
                      ? null
                      : () => _requestPermission(Permission.sms, 'SMS'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.photo_library,
                    color: _storagePermissionGranted
                        ? AppColors.successGreen
                        : AppColors.textGray,
                  ),
                  title: const Text('Storage Access'),
                  subtitle: Text(
                    _storagePermissionGranted
                        ? 'Granted - Used for document uploads'
                        : 'Not granted - Tap to enable',
                  ),
                  trailing: _storagePermissionGranted
                      ? const Icon(Icons.check_circle,
                          color: AppColors.successGreen)
                      : const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: _storagePermissionGranted
                      ? null
                      : () => _requestPermission(Permission.storage, 'Storage'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.camera_alt,
                    color: _cameraPermissionGranted
                        ? AppColors.successGreen
                        : AppColors.textGray,
                  ),
                  title: const Text('Camera Access'),
                  subtitle: Text(
                    _cameraPermissionGranted
                        ? 'Granted - Used to capture documents'
                        : 'Not granted - Tap to enable',
                  ),
                  trailing: _cameraPermissionGranted
                      ? const Icon(Icons.check_circle,
                          color: AppColors.successGreen)
                      : const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: _cameraPermissionGranted
                      ? null
                      : () => _requestPermission(Permission.camera, 'Camera'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Data & Privacy Section
          _buildSectionHeader('Data & Privacy'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading:
                      const Icon(Icons.download, color: AppColors.primaryBlue),
                  title: const Text('Download My Data'),
                  subtitle: const Text('Export your data'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Data export coming soon'),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading:
                      const Icon(Icons.privacy_tip, color: AppColors.primaryBlue),
                  title: const Text('Privacy Policy'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Privacy policy coming soon'),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading:
                      const Icon(Icons.description, color: AppColors.primaryBlue),
                  title: const Text('Terms of Service'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Terms of service coming soon'),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // About Section
          _buildSectionHeader('About'),
          Card(
            child: Column(
              children: [
                const ListTile(
                  leading: Icon(Icons.info, color: AppColors.primaryBlue),
                  title: Text('App Version'),
                  subtitle: Text('1.0.0'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.help, color: AppColors.primaryBlue),
                  title: const Text('Help & Support'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Help center coming soon'),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.feedback, color: AppColors.primaryBlue),
                  title: const Text('Send Feedback'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Feedback form coming soon'),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Danger Zone
          _buildSectionHeader('Danger Zone'),
          Card(
            color: AppColors.dangerRed.withValues(alpha: 0.05),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.logout, color: AppColors.dangerRed),
                  title: const Text(
                    'Logout',
                    style: TextStyle(color: AppColors.dangerRed),
                  ),
                  subtitle: const Text('Sign out of your account'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () async {
                    await authProvider.logout();
                    if (!mounted) return;
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading:
                      const Icon(Icons.delete_forever, color: AppColors.dangerRed),
                  title: const Text(
                    'Delete Account',
                    style: TextStyle(color: AppColors.dangerRed),
                  ),
                  subtitle: const Text('Permanently delete your account'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: _showDeleteAccountDialog,
                ),
              ],
            ),
          ),

          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Color _kycColor(int kycStatus) => switch (kycStatus) {
        2 => AppColors.successGreen,
        1 => Colors.orange,
        3 => AppColors.dangerRed,
        _ => AppColors.textGray,
      };

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.textGray,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
