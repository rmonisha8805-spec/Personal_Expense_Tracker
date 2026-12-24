import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../services/user_profile_service.dart';
import 'focus_aware_text_form_field.dart';

/// Opens a dialog that lets the user update their saved monthly income (INR).
/// Returns `true` if the income was successfully updated.
Future<bool> showEditIncomeDialog({
  required BuildContext context,
  required String uid,
  required double currentIncome,
  UserProfileService? profileService,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => _EditIncomeDialog(
      uid: uid,
      currentIncome: currentIncome,
      profileService: profileService ?? UserProfileService(),
    ),
  );

  return result == true;
}

class _EditIncomeDialog extends StatefulWidget {
  const _EditIncomeDialog({
    required this.uid,
    required this.currentIncome,
    required this.profileService,
  });

  final String uid;
  final double currentIncome;
  final UserProfileService profileService;

  @override
  State<_EditIncomeDialog> createState() => _EditIncomeDialogState();
}

class _EditIncomeDialogState extends State<_EditIncomeDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _incomeController;

  bool _isSaving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final initialText = widget.currentIncome == widget.currentIncome.roundToDouble()
        ? widget.currentIncome.toInt().toString()
        : widget.currentIncome.toStringAsFixed(2);
    _incomeController = TextEditingController(text: initialText);
  }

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
      _errorText = null;
    });

    try {
      await widget.profileService.updateMonthlyIncome(
        uid: widget.uid,
        income: parsed,
      );

      if (!mounted) return;
      Navigator.pop(context, true);
    } on FirebaseException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = e.code == 'permission-denied'
            ? 'Could not update monthly income. Please check Firestore rules and try again.'
            : 'Could not save monthly income. Please check your connection and try again.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorText = 'Something went wrong. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      title: Text(
        'Edit Monthly Income',
        style: GoogleFonts.getFont(
          'Manrope',
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF182B59),
        ),
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Enter your updated monthly income in INR (₹).',
              style: GoogleFonts.getFont(
                'Manrope',
                fontSize: 13,
                color: const Color(0xFF374151),
              ),
            ),
            const SizedBox(height: 16),
            FocusAwareTextFormField(
              label: 'Monthly Income',
              controller: _incomeController,
              enabled: !_isSaving,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              autofocus: true,
              decoration: InputDecoration(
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
            if (_errorText != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorText!,
                style: GoogleFonts.getFont(
                  'Manrope',
                  fontSize: 12,
                  color: Colors.red.shade700,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context, false),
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
          onPressed: _isSaving ? null : _saveIncome,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF182B59),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(
                  'Save',
                  style: GoogleFonts.getFont(
                    'Manrope',
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
      ],
    );
  }
}
