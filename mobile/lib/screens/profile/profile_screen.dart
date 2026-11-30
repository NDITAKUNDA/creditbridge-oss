import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../providers/auth_provider.dart';
import '../../services/user_api_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final UserApiService _userService = UserApiService();
  final ImagePicker _picker = ImagePicker();

  Uint8List? _profileImageBytes;
  bool _loadingPhoto = true;
  bool _uploadingPhoto = false;
  bool _uploadingDoc = false;

  @override
  void initState() {
    super.initState();
    _loadProfilePhoto();
  }

  // ── Data loading ────────────────────────────────────────────────────────────

  Future<void> _loadProfilePhoto() async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    try {
      final bytes = await _userService.getProfileImageBytes(user.id);
      if (mounted) setState(() => _profileImageBytes = bytes);
    } catch (_) {
      // Silently ignore — placeholder will show
    } finally {
      if (mounted) setState(() => _loadingPhoto = false);
    }
  }

  // ── Profile photo ────────────────────────────────────────────────────────────

  Future<void> _pickAndUploadPhoto(ImageSource source) async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    // Request permission before opening picker
    final permission =
        source == ImageSource.camera ? Permission.camera : Permission.photos;
    final status = await permission.request();

    if (!status.isGranted) {
      if (!mounted) return;
      _showPermissionDenied(source == ImageSource.camera ? 'Camera' : 'Photos');
      return;
    }

    final XFile? picked = await _picker.pickImage(
      source: source,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
    );
    if (picked == null) return;

    setState(() => _uploadingPhoto = true);
    try {
      final mimeType = picked.mimeType ??
          (picked.path.toLowerCase().endsWith('.png')
              ? 'image/png'
              : 'image/jpeg');

      await _userService.uploadProfileImage(
        userId: user.id,
        filePath: picked.path,
        mimeType: mimeType,
      );

      // Reload the fresh image from the server
      final bytes = await _userService.getProfileImageBytes(user.id);

      // Refresh the full user object so kycStatus / paths stay in sync
      // Capture provider before the await gap to satisfy lint rule
      if (!mounted) return;
      final authProvider = context.read<AuthProvider>();
      await authProvider.refreshCurrentUser();

      if (mounted) {
        setState(() => _profileImageBytes = bytes);
        _showSuccess('Profile photo updated.');
      }
    } catch (e) {
      if (mounted) _showError(e.toString());
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  void _showPhotoSourceSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Choose Photo Source',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading:
                  const Icon(Icons.camera_alt, color: AppColors.primaryBlue),
              title: const Text('Take a photo'),
              onTap: () {
                Navigator.pop(context);
                _pickAndUploadPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.photo_library, color: AppColors.primaryBlue),
              title: const Text('Choose from gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickAndUploadPhoto(ImageSource.gallery);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ── ID Document ──────────────────────────────────────────────────────────────

  Future<void> _pickAndUploadDocument(ImageSource? source) async {
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    String? filePath;
    String mimeType = 'image/jpeg';

    if (source != null) {
      // Camera or gallery — image only
      final permission =
          source == ImageSource.camera ? Permission.camera : Permission.photos;
      final status = await permission.request();
      if (!status.isGranted) {
        if (!mounted) return;
        _showPermissionDenied(
            source == ImageSource.camera ? 'Camera' : 'Photos');
        return;
      }

      final XFile? picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 90,
      );
      if (picked == null) return;
      filePath = picked.path;
      mimeType = picked.mimeType ??
          (filePath.toLowerCase().endsWith('.png')
              ? 'image/png'
              : 'image/jpeg');
    } else {
      // File picker — accepts PDF as well
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
      );
      if (result == null || result.files.single.path == null) return;
      filePath = result.files.single.path!;
      final ext = filePath.split('.').last.toLowerCase();
      mimeType = ext == 'pdf' ? 'application/pdf' : 'image/jpeg';
    }

    setState(() => _uploadingDoc = true);
    try {
      await _userService.uploadIdDocument(
        userId: user.id,
        filePath: filePath,
        mimeType: mimeType,
      );

      if (!mounted) return;
      final authProvider = context.read<AuthProvider>();
      await authProvider.refreshCurrentUser();

      if (mounted) {
        setState(() {});
        _showSuccess(
            'ID document uploaded. Your verification is now Pending review.');
      }
    } catch (e) {
      if (mounted) _showError(e.toString());
    } finally {
      if (mounted) setState(() => _uploadingDoc = false);
    }
  }

  void _showDocSourceSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Upload ID Document',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 4),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                'Accepted: National ID, Passport, Driver\'s Licence\nFormats: JPEG, PNG, PDF — max 5 MB',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.textGray),
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading:
                  const Icon(Icons.camera_alt, color: AppColors.primaryBlue),
              title: const Text('Scan with camera'),
              onTap: () {
                Navigator.pop(context);
                _pickAndUploadDocument(ImageSource.camera);
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.photo_library, color: AppColors.primaryBlue),
              title: const Text('Choose image from gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickAndUploadDocument(ImageSource.gallery);
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.attach_file, color: AppColors.primaryBlue),
              title: const Text('Choose file (PDF supported)'),
              onTap: () {
                Navigator.pop(context);
                _pickAndUploadDocument(null);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────────────────

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: AppColors.successGreen,
    ));
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message.replaceFirst('Exception: ', '')),
      backgroundColor: AppColors.dangerRed,
    ));
  }

  void _showPermissionDenied(String permName) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('$permName Permission Required'),
        content: Text(
            '$permName access is needed to upload your document. Please enable it in your device settings.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                openAppSettings();
              },
              child: const Text('Open Settings')),
        ],
      ),
    );
  }

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back,
              color: isDark ? AppColors.darkTextPrimary : AppColors.textDark),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Profile & Verification',
          style: TextStyle(
            color: isDark ? AppColors.darkTextPrimary : AppColors.textDark,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // ── Profile Photo ──────────────────────────────────────────────────
          _buildSectionHeader('Profile Photo'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      _buildAvatar(user),
                      if (_uploadingPhoto)
                        const Positioned(
                          bottom: 0,
                          right: 0,
                          child: SizedBox(
                            width: 28,
                            height: 28,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          ),
                        )
                      else
                        GestureDetector(
                          onTap: _showPhotoSourceSheet,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: AppColors.primaryBlue,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.camera_alt,
                                color: Colors.white, size: 18),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    user?.fullName ?? 'Unknown',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user?.phone ?? '',
                    style: const TextStyle(
                        color: AppColors.textGray, fontSize: 14),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _uploadingPhoto ? null : _showPhotoSourceSheet,
                    icon: const Icon(Icons.photo_camera),
                    label: const Text('Change Photo'),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // ── KYC / ID Verification ─────────────────────────────────────────
          _buildSectionHeader('Identity Verification (KYC)'),
          _buildKycStatusCard(user),

          const SizedBox(height: 16),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Upload ID Document',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Upload a clear photo or scan of your National ID, Passport, or Driver\'s Licence to verify your identity. '
                    'Verified users receive higher credit score confidence and access to more lenders.',
                    style: TextStyle(
                        color: AppColors.textGray, fontSize: 13, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  if (user?.idDocumentPath != null) ...[
                    const Row(
                      children: [
                        Icon(Icons.check_circle,
                            color: AppColors.successGreen, size: 18),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Document uploaded',
                            style: TextStyle(color: AppColors.successGreen),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _uploadingDoc ? null : _showDocSourceSheet,
                      icon: _uploadingDoc
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.upload_file),
                      label: Text(
                        _uploadingDoc
                            ? 'Uploading…'
                            : user?.idDocumentPath != null
                                ? 'Replace Document'
                                : 'Upload Document',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // ── Privacy note ──────────────────────────────────────────────────
          _buildSectionHeader('Privacy'),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lock_outline,
                      color: AppColors.primaryBlue, size: 20),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Your photos and ID documents are stored securely on our servers and are only accessible to you and authorised CreditBridge staff. '
                      'They are never shared with lenders without your explicit consent.',
                      style: TextStyle(fontSize: 13, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 40),
        ],
      ),
    );
  }

  // ── Sub-widgets ──────────────────────────────────────────────────────────────

  Widget _buildAvatar(user) {
    if (_loadingPhoto) {
      return const CircleAvatar(
        radius: 50,
        backgroundColor: AppColors.primaryBlue,
        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
      );
    }

    if (_profileImageBytes != null) {
      return CircleAvatar(
        radius: 50,
        backgroundImage: MemoryImage(_profileImageBytes!),
      );
    }

    return CircleAvatar(
      radius: 50,
      backgroundColor: AppColors.primaryBlue,
      child: Text(
        user?.fullName.substring(0, 1).toUpperCase() ?? 'U',
        style: const TextStyle(
            color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildKycStatusCard(user) {
    final kycLabel = user?.kycLabel ?? 'Unverified';
    final kycStatus = user?.kycStatus ?? 0;

    final (Color color, IconData icon, String description) =
        switch (kycStatus) {
      2 => (
          AppColors.successGreen,
          Icons.verified_user,
          'Your identity has been verified. You have full access to CreditBridge features.'
        ),
      1 => (
          Colors.orange,
          Icons.hourglass_top,
          'Your document has been received and is being reviewed. This usually takes 1–2 business days.'
        ),
      3 => (
          AppColors.dangerRed,
          Icons.cancel,
          'Your document was rejected. Please upload a clearer or different document.'
        ),
      _ => (
          AppColors.textGray,
          Icons.shield_outlined,
          'Your identity has not been verified yet. Upload an ID document to get started.'
        ),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('KYC Status: ',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          kycLabel,
                          style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.bold,
                              fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(
                        color: AppColors.textGray, fontSize: 13, height: 1.3),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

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
