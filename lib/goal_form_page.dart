import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'models/goal.dart';
import 'services/goal_service.dart';
import 'services/user_profile_service.dart';
import 'widgets/app_feedback.dart';
import 'widgets/focus_aware_text_form_field.dart';

/// Separate screen for adding a new savings goal or editing an existing one.
class GoalFormPage extends StatefulWidget {
  const GoalFormPage({
    super.key,
    required this.uid,
    this.existingGoal,
  });

  final String uid;
  final Goal? existingGoal;

  @override
  State<GoalFormPage> createState() => _GoalFormPageState();
}

class _GoalFormPageState extends State<GoalFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _goalService = GoalService();

  late final TextEditingController _titleController;
  late final TextEditingController _targetController;
  late final TextEditingController _currentController;

  bool _isSaving = false;

  bool get _isEditing => widget.existingGoal != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingGoal;
    _titleController = TextEditingController(text: existing?.title ?? '');

    if (existing != null) {
      final isTargetWhole =
          existing.targetAmount == existing.targetAmount.roundToDouble();
      _targetController = TextEditingController(
        text: isTargetWhole
            ? existing.targetAmount.toInt().toString()
            : existing.targetAmount.toStringAsFixed(2),
      );

      final isCurrentWhole =
          existing.currentAmount == existing.currentAmount.roundToDouble();
      _currentController = TextEditingController(
        text: isCurrentWhole
            ? existing.currentAmount.toInt().toString()
            : existing.currentAmount.toStringAsFixed(2),
      );
    } else {
      _targetController = TextEditingController();
      _currentController = TextEditingController(text: '0');
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _targetController.dispose();
    _currentController.dispose();
    super.dispose();
  }

  Future<void> _saveGoal() async {
    if (!_formKey.currentState!.validate()) return;

    final targetParsed = UserProfileService.parseIncomeInput(
      _targetController.text,
    );
    final currentParsed = UserProfileService.parseIncomeInput(
      _currentController.text,
    );

    if (targetParsed == null || currentParsed == null) return;

    setState(() {
      _isSaving = true;
    });

    try {
      if (_isEditing) {
        await _goalService.updateGoal(
          uid: widget.uid,
          goalId: widget.existingGoal!.id,
          title: _titleController.text,
          targetAmount: targetParsed,
          currentAmount: currentParsed,
        );
      } else {
        await _goalService.addGoal(
          uid: widget.uid,
          title: _titleController.text,
          targetAmount: targetParsed,
          currentAmount: currentParsed,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppFeedback.snackBar(
          _isEditing ? 'Savings goal updated.' : 'Savings goal created.',
          type: AppFeedbackType.success,
        ),
      );
      Navigator.pop(context, true);
    } on FirebaseException catch (e) {
      if (!mounted) return;
      final message = e.code == 'permission-denied'
          ? 'Could not save goal. Please check your Firestore rules.'
          : 'Could not save goal. Please check your connection and try again.';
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
    return Scaffold(
      backgroundColor: const Color(0xFFE5E7EB),
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Edit Savings Goal' : 'New Savings Goal',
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
              // Goal Title
              FocusAwareTextFormField(
                label: 'Goal Title (e.g. New Laptop)',
                controller: _titleController,
                enabled: !_isSaving,
                textCapitalization: TextCapitalization.sentences,
                decoration: _inputDecoration('Goal Title (e.g. New Laptop)'),
                validator: GoalService.validateTitle,
              ),

              const SizedBox(height: 16),

              // Target Amount (INR)
              FocusAwareTextFormField(
                label: 'Target Amount (INR)',
                controller: _targetController,
                enabled: !_isSaving,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: _inputDecoration('Target Amount (INR)', prefixText: '₹ '),
                validator: GoalService.validateTargetAmount,
              ),

              const SizedBox(height: 16),

              // Current Saved Amount (INR)
              FocusAwareTextFormField(
                label: 'Amount Already Saved (INR)',
                controller: _currentController,
                enabled: !_isSaving,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: _inputDecoration('Amount Already Saved (INR)', prefixText: '₹ '),
                validator: (val) => GoalService.validateCurrentAmount(
                  val,
                  _targetController.text,
                ),
              ),

              const SizedBox(height: 28),

              // Save Button
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveGoal,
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
                          _isEditing ? 'SAVE CHANGES' : 'CREATE GOAL',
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
