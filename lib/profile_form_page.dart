import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'services/auth_service.dart';
import 'services/user_profile_service.dart';
import 'widgets/app_feedback.dart';
import 'widgets/focus_aware_text_form_field.dart';

/// Screen for editing user profile details (Full Name, Age, Gender, Profession, Monthly Income).
class ProfileFormPage extends StatefulWidget {
  const ProfileFormPage({
    super.key,
    required this.uid,
    required this.profileData,
    required this.monthlyIncome,
  });

  final String uid;
  final Map<String, dynamic> profileData;
  final double monthlyIncome;

  @override
  State<ProfileFormPage> createState() => _ProfileFormPageState();
}

class _ProfileFormPageState extends State<ProfileFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _profileService = UserProfileService();

  late final TextEditingController _fullNameController;
  late final TextEditingController _ageController;
  late final TextEditingController _professionController;
  late final TextEditingController _incomeController;

  String? _selectedGender;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final data = widget.profileData;
    _fullNameController = TextEditingController(
      text: (data['fullName'] as String?) ?? '',
    );
    _ageController = TextEditingController(
      text: data['age']?.toString() ?? '',
    );
    _professionController = TextEditingController(
      text: (data['profession'] as String?) ?? '',
    );

    final isIncomeWhole =
        widget.monthlyIncome == widget.monthlyIncome.roundToDouble();
    _incomeController = TextEditingController(
      text: isIncomeWhole
          ? widget.monthlyIncome.toInt().toString()
          : widget.monthlyIncome.toStringAsFixed(2),
    );

    final genderRaw = data['gender'] as String?;
    _selectedGender = kGenderOptions.contains(genderRaw) ? genderRaw : null;
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _ageController.dispose();
    _professionController.dispose();
    _incomeController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    final parsedAge = int.tryParse(_ageController.text.trim());
    final parsedIncome = UserProfileService.parseIncomeInput(_incomeController.text);

    if (parsedAge == null || parsedIncome == null) return;

    setState(() {
      _isSaving = true;
    });

    try {
      await _profileService.updateProfile(
        uid: widget.uid,
        fullName: _fullNameController.text,
        age: parsedAge,
        gender: _selectedGender,
        profession: _professionController.text,
        monthlyIncome: parsedIncome,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppFeedback.snackBar(
          'Profile updated successfully.',
          type: AppFeedbackType.success,
        ),
      );
      Navigator.pop(context, true);
    } on FirebaseException catch (e) {
      if (!mounted) return;
      final message = e.code == 'permission-denied'
          ? 'Could not update profile. Please check your Firestore rules.'
          : 'Could not update profile. Please check your connection and try again.';
      ScaffoldMessenger.of(context).showSnackBar(
        AppFeedback.snackBar(message, type: AppFeedbackType.error),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppFeedback.snackBar(
          'Something went wrong. Please try again.',
          type: AppFeedbackType.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  InputDecoration _inputDecoration(String label, {String? prefixText}) {
    return InputDecoration(
      hintText: label,
      prefixText: prefixText,
      hintStyle: GoogleFonts.getFont('Manrope'),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.profileData;
    final username = (data['username'] as String?) ?? '';
    final email = (data['email'] as String?) ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFFE5E7EB),
      appBar: AppBar(
        title: Text(
          'Edit Profile',
          style: GoogleFonts.getFont(
            'Manrope',
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color(0xFF182B59),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Non-editable info card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Account Identity (Immutable)',
                      style: GoogleFonts.getFont(
                        'Manrope',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF374151),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (username.isNotEmpty) ...[
                      Text(
                        'Username: @$username',
                        style: GoogleFonts.getFont(
                          'Manrope',
                          fontSize: 13,
                          color: const Color(0xFF182B59),
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                    Text(
                      'Email: $email',
                      style: GoogleFonts.getFont(
                        'Manrope',
                        fontSize: 13,
                        color: const Color(0xFF182B59),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Full Name
              FocusAwareTextFormField(
                label: 'Full Name',
                controller: _fullNameController,
                enabled: !_isSaving,
                textCapitalization: TextCapitalization.words,
                decoration: _inputDecoration('Full Name'),
                validator: UserProfileService.validateFullName,
              ),

              const SizedBox(height: 16),

              // Age & Gender Row
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: FocusAwareTextFormField(
                      label: 'Age',
                      controller: _ageController,
                      enabled: !_isSaving,
                      keyboardType: TextInputType.number,
                      decoration: _inputDecoration('Age'),
                      validator: UserProfileService.validateAge,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedGender,
                      decoration: _inputDecoration('Gender (Optional)'),
                      items: [
                        const DropdownMenuItem<String>(
                          value: null,
                          child: Text('Prefer not to say'),
                        ),
                        ...kGenderOptions.map(
                          (gender) => DropdownMenuItem<String>(
                            value: gender,
                            child: Text(gender),
                          ),
                        ),
                      ],
                      onChanged: _isSaving
                          ? null
                          : (value) {
                              setState(() {
                                _selectedGender = value;
                              });
                            },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Profession
              FocusAwareTextFormField(
                label: 'Profession',
                controller: _professionController,
                enabled: !_isSaving,
                textCapitalization: TextCapitalization.words,
                decoration: _inputDecoration('Profession'),
                validator: UserProfileService.validateProfession,
              ),

              const SizedBox(height: 16),

              // Monthly Income
              FocusAwareTextFormField(
                label: 'Monthly Income (INR)',
                controller: _incomeController,
                enabled: !_isSaving,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration:
                    _inputDecoration('Monthly Income (INR)', prefixText: '₹ '),
                validator: UserProfileService.validateMonthlyIncomeInput,
              ),

              const SizedBox(height: 28),

              // Save Button
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF182B59),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          'SAVE CHANGES',
                          style: GoogleFonts.getFont(
                            'Manrope',
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
