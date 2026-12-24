import 'dart:io';

import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'profile_form_page.dart';
import 'services/local_profile_photo_service.dart';
import 'services/user_profile_service.dart';
import 'settings_page.dart';
import 'widgets/app_feedback.dart';

/// Displays the signed-in user's saved personal information and monthly income
/// with profile photo upload/removal, Edit Profile, and Settings access in the header.
class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.uid,
    required this.profileData,
    required this.monthlyIncome,
    required this.localProfilePhotoPath,
    required this.onLocalPhotoChanged,
  });

  final String uid;
  final Map<String, dynamic> profileData;
  final double monthlyIncome;
  final String? localProfilePhotoPath;
  final ValueChanged<String?> onLocalPhotoChanged;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final LocalProfilePhotoService _photoStorage = LocalProfilePhotoService();
  final ImagePicker _imagePicker = ImagePicker();
  bool _isUploadingPhoto = false;

  void _openEditProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProfileFormPage(
          uid: widget.uid,
          profileData: widget.profileData,
          monthlyIncome: widget.monthlyIncome,
        ),
      ),
    );
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => SettingsPage(uid: widget.uid)),
    );
  }

  Future<void> _pickAndSavePhoto() async {
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (picked == null) return;

      setState(() => _isUploadingPhoto = true);
      final savedPath = await _photoStorage.savePhoto(
        uid: widget.uid,
        imageFile: picked,
      );
      widget.onLocalPhotoChanged(savedPath);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppFeedback.snackBar(
          'Profile photo updated successfully.',
          type: AppFeedbackType.success,
        ),
      );
    } on FormatException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppFeedback.snackBar(error.message, type: AppFeedbackType.error),
      );
    } on FileSystemException catch (error, stackTrace) {
      debugPrint('Local profile photo save failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppFeedback.snackBar(
          'Could not save the selected photo on this device.',
          type: AppFeedbackType.error,
        ),
      );
    } on PlatformException catch (error, stackTrace) {
      debugPrint(
        'Profile photo gallery picker failed: '
        'code=${error.code}, message=${error.message}',
      );
      debugPrintStack(stackTrace: stackTrace);
      if (error.code == 'cancelled' || error.code == 'canceled') return;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppFeedback.snackBar(
          'Could not open the photo gallery. Please try again.',
          type: AppFeedbackType.error,
        ),
      );
    } catch (error, stackTrace) {
      debugPrint('Unexpected local profile photo failure: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppFeedback.snackBar(
          'Could not save the selected photo. Please try again.',
          type: AppFeedbackType.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  Future<void> _removePhoto() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Remove Profile Photo?',
          style: GoogleFonts.getFont(
            'Manrope',
            fontWeight: FontWeight.w700,
            color: const Color(0xFF182B59),
          ),
        ),
        content: Text(
          'Are you sure you want to remove your profile photo?',
          style: GoogleFonts.getFont('Manrope', color: const Color(0xFF374151)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.getFont(
                'Manrope',
                fontWeight: FontWeight.w600,
                color: const Color(0xFF374151),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            child: Text(
              'Remove',
              style: GoogleFonts.getFont(
                'Manrope',
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isUploadingPhoto = true;
    });

    try {
      await _photoStorage.removePhoto(widget.uid);
      widget.onLocalPhotoChanged(null);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppFeedback.snackBar(
          'Profile photo removed.',
          type: AppFeedbackType.success,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppFeedback.snackBar(
          'Could not remove profile photo.',
          type: AppFeedbackType.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingPhoto = false;
        });
      }
    }
  }

  void _showPhotoOptions(bool hasPhoto) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Profile Photo',
                style: GoogleFonts.getFont(
                  'Manrope',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF182B59),
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: Color(0xFF182B59),
                ),
                title: Text(
                  hasPhoto ? 'Change Photo' : 'Upload Photo from Gallery',
                  style: GoogleFonts.getFont(
                    'Manrope',
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickAndSavePhoto();
                },
              ),
              if (hasPhoto)
                ListTile(
                  leading: Icon(
                    Icons.delete_outline,
                    color: Colors.red.shade700,
                  ),
                  title: Text(
                    'Remove Photo',
                    style: GoogleFonts.getFont(
                      'Manrope',
                      fontWeight: FontWeight.w600,
                      color: Colors.red.shade700,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _removePhoto();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.profileData;
    final fullName = (data['fullName'] as String?) ?? 'MoneyNest User';
    final username = (data['username'] as String?) ?? '';
    final email = (data['email'] as String?) ?? '';
    final age = data['age'];
    final gender = data['gender'] as String?;
    final profession = (data['profession'] as String?) ?? '';
    final localPhotoPath = widget.localProfilePhotoPath;
    final initial = fullName.trim().isNotEmpty
        ? fullName.trim()[0].toUpperCase()
        : 'M';
    final hasPhoto = localPhotoPath != null && localPhotoPath.isNotEmpty;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Card with Profile Heading, Avatar & Settings Icon
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Stack(
                  children: [
                    GestureDetector(
                      onTap: _isUploadingPhoto
                          ? null
                          : () => _showPhotoOptions(hasPhoto),
                      child: CircleAvatar(
                        radius: 30,
                        backgroundColor: const Color(0xFF182B59),
                        child: _isUploadingPhoto
                            ? SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : hasPhoto
                            ? ClipOval(
                                child: Image.file(
                                  File(localPhotoPath),
                                  width: 60,
                                  height: 60,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      Center(
                                        child: Text(
                                          initial,
                                          style: GoogleFonts.getFont(
                                            'Manrope',
                                            fontSize: 22,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                ),
                              )
                            : Text(
                                initial,
                                style: GoogleFonts.getFont(
                                  'Manrope',
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: GestureDetector(
                        onTap: _isUploadingPhoto
                            ? null
                            : () => _showPhotoOptions(hasPhoto),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF182B59),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(
                            Icons.camera_alt,
                            size: 12,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fullName,
                        style: GoogleFonts.getFont(
                          'Manrope',
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF182B59),
                        ),
                      ),
                      if (username.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          '@$username',
                          style: GoogleFonts.getFont(
                            'Manrope',
                            fontSize: 13,
                            color: const Color(0xFF374151),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Settings',
                  onPressed: _openSettings,
                  icon: const Icon(Icons.settings_outlined),
                  color: const Color(0xFF182B59),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Saved Profile Details Card with Edit Profile Button
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Profile Details',
                      style: GoogleFonts.getFont(
                        'Manrope',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF182B59),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _openEditProfile,
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF182B59),
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: Text(
                        'Edit Profile',
                        style: GoogleFonts.getFont(
                          'Manrope',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _ProfileDetailRow(label: 'Full Name', value: fullName),
                if (username.isNotEmpty)
                  _ProfileDetailRow(label: 'Username', value: '@$username'),
                _ProfileDetailRow(label: 'Email', value: email),
                if (age != null) _ProfileDetailRow(label: 'Age', value: '$age'),
                if (gender != null && gender.isNotEmpty)
                  _ProfileDetailRow(label: 'Gender', value: gender),
                if (profession.isNotEmpty)
                  _ProfileDetailRow(label: 'Profession', value: profession),
                const Divider(height: 24, color: Color(0xFFE5E7EB)),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Monthly Income',
                            style: GoogleFonts.getFont(
                              'Manrope',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF374151),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            UserProfileService.formatInr(widget.monthlyIncome),
                            style: GoogleFonts.getFont(
                              'Manrope',
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF182B59),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileDetailRow extends StatelessWidget {
  const _ProfileDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: GoogleFonts.getFont(
                'Manrope',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF374151),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.getFont(
                'Manrope',
                fontSize: 13,
                color: const Color(0xFF182B59),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
