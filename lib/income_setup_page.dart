import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'services/auth_service.dart';
import 'services/user_profile_service.dart';
import 'widgets/app_feedback.dart';
import 'widgets/focus_aware_text_form_field.dart';

/// Mandatory one-time setup screen shown after authentication when a user
/// has not yet saved a valid monthly income in Firestore.
class IncomeSetupPage extends StatefulWidget {
  const IncomeSetupPage({
    super.key,
    required this.uid,
    required this.fullName,
  });

  final String uid;
  final String fullName;

  @override
  State<IncomeSetupPage> createState() => _IncomeSetupPageState();
}

class _IncomeSetupPageState extends State<IncomeSetupPage> {
  final _formKey = GlobalKey<FormState>();
  final _incomeController = TextEditingController();
  final _profileService = UserProfileService();
  final _authService = AuthService();

  bool _isSaving = false;
  bool _isLoggingOut = false;

  @override
  void dispose() {
    _incomeController.dispose();
    super.dispose();
  }

  Future<void> _saveIncome() async {
    if (!_formKey.currentState!.validate()) return;

    final parsed = UserProfileService.parseIncomeInput(_incomeController.text);
    if (parsed == null) return;

    setState(() {
      _isSaving = true;
    });

    try {
      await _profileService.updateMonthlyIncome(
        uid: widget.uid,
        income: parsed,
      );
      // AuthGate listens to users/{uid} and automatically switches to
      // MainNavigationPage once monthlyIncome is saved.
    } on FirebaseException catch (e) {
      if (!mounted) return;
      final message = e.code == 'permission-denied'
          ? 'Could not save monthly income. Please make sure the updated Firestore rules are deployed.'
          : 'Could not save monthly income. Please check your internet connection and try again.';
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

  Future<void> _confirmAndLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          'Logout',
          style: GoogleFonts.getFont(
            'Manrope',
            fontWeight: FontWeight.w700,
            color: const Color(0xFF182B59),
          ),
        ),
        content: Text(
          'Are you sure you want to log out of MoneyNest?',
          style: GoogleFonts.getFont(
            'Manrope',
            color: const Color(0xFF374151),
          ),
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
              backgroundColor: const Color(0xFF182B59),
              foregroundColor: Colors.white,
            ),
            child: Text(
              'Logout',
              style: GoogleFonts.getFont(
                'Manrope',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (shouldLogout != true) return;

    setState(() {
      _isLoggingOut = true;
    });

    try {
      await _authService.logout();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppFeedback.snackBar(
          'Failed to log out. Please try again.',
          type: AppFeedbackType.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoggingOut = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final firstName = widget.fullName.trim().split(RegExp(r'\s+')).first;

    return Scaffold(
      backgroundColor: const Color(0xFFE5E7EB),
      appBar: AppBar(
        title: Text(
          'Initial Setup',
          style: GoogleFonts.getFont(
            'Manrope',
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color(0xFF182B59),
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: (_isSaving || _isLoggingOut) ? null : _confirmAndLogout,
            icon: _isLoggingOut
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(25),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5E7EB),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.trending_up_rounded,
                      color: Color(0xFF182B59),
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Welcome, $firstName!',
                    style: GoogleFonts.getFont(
                      'Manrope',
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF182B59),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Set your monthly income in INR (₹) to finish setting up your dashboard and calculate your available balance. You can edit this anytime later.',
                    style: GoogleFonts.getFont(
                      'Manrope',
                      fontSize: 14,
                      color: const Color(0xFF374151),
                    ),
                  ),
                  const SizedBox(height: 24),
                  FocusAwareTextFormField(
                    label: 'Monthly Income',
                    controller: _incomeController,
                    enabled: !_isSaving,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      helperText: 'e.g. 45000',
                      prefixText: '₹ ',
                      hintStyle: GoogleFonts.getFont('Manrope'),
                      filled: true,
                      fillColor: const Color(0xFFE5E7EB),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    validator: UserProfileService.validateMonthlyIncomeInput,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Must be greater than ₹0 and up to ₹1,00,00,00,000.',
                    style: GoogleFonts.getFont(
                      'Manrope',
                      fontSize: 12,
                      color: const Color(0xFF374151),
                    ),
                  ),
                  const SizedBox(height: 26),
                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _saveIncome,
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
                              'SAVE & CONTINUE',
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
        ),
      ),
    );
  }
}
