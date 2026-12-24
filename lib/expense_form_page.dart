import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'models/expense.dart';
import 'services/expense_service.dart';
import 'services/user_profile_service.dart';
import 'widgets/app_feedback.dart';
import 'widgets/focus_aware_text_form_field.dart';
import 'services/notification_service.dart';

/// Separate screen for both adding a new expense and editing an existing one.
class ExpenseFormPage extends StatefulWidget {
  const ExpenseFormPage({
    super.key,
    required this.uid,
    this.existingExpense,
  });

  final String uid;
  final Expense? existingExpense;

  @override
  State<ExpenseFormPage> createState() => _ExpenseFormPageState();
}

class _ExpenseFormPageState extends State<ExpenseFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _expenseService = ExpenseService();

  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late String _selectedCategory;
  late DateTime _selectedDate;

  bool _isSaving = false;

  bool get _isEditing => widget.existingExpense != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingExpense;
    _titleController = TextEditingController(text: existing?.title ?? '');

    if (existing != null) {
      final isWhole = existing.amount == existing.amount.roundToDouble();
      _amountController = TextEditingController(
        text: isWhole
            ? existing.amount.toInt().toString()
            : existing.amount.toStringAsFixed(2),
      );
      _selectedCategory = kExpenseCategories.contains(existing.category)
          ? existing.category
          : kExpenseCategories.last;
      _selectedDate = DateTime(
        existing.date.year,
        existing.date.month,
        existing.date.day,
      );
    } else {
      _amountController = TextEditingController();
      _selectedCategory = kExpenseCategories.first;
      final now = DateTime.now();
      _selectedDate = DateTime(now.year, now.month, now.day);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 1, 12, 31),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF182B59),
              onPrimary: Colors.white,
              onSurface: Color(0xFF182B59),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDate = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  Future<void> _saveExpense() async {
    if (!_formKey.currentState!.validate()) return;

    final parsedAmount = UserProfileService.parseIncomeInput(
      _amountController.text,
    );
    if (parsedAmount == null) return;

    setState(() {
      _isSaving = true;
    });

    try {
      if (_isEditing) {
        await _expenseService.updateExpense(
          uid: widget.uid,
          expenseId: widget.existingExpense!.id,
          title: _titleController.text,
          amount: parsedAmount,
          category: _selectedCategory,
          date: _selectedDate,
        );
      } else {
        await _expenseService.addExpense(
          uid: widget.uid,
          title: _titleController.text,
          amount: parsedAmount,
          category: _selectedCategory,
          date: _selectedDate,
        );
        try {
          await NotificationService.instance.notifyExpenseAdded(
            amount: parsedAmount,
            category: _selectedCategory,
          );
        } catch (_) {
          // A local notification failure must not turn a saved expense into a save error.
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppFeedback.snackBar(
          _isEditing ? 'Expense updated.' : 'Expense added.',
          type: AppFeedbackType.success,
        ),
      );
      Navigator.pop(context, true);
    } on FirebaseException catch (e) {
      if (!mounted) return;
      final message = e.code == 'permission-denied'
          ? 'Could not save expense. Please make sure the updated Firestore rules are deployed.'
          : 'Could not save expense. Please check your connection and try again.';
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
          _isEditing ? 'Edit Expense' : 'Add Expense',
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
              // Expense Title
              FocusAwareTextFormField(
                label: 'Expense Title',
                controller: _titleController,
                enabled: !_isSaving,
                textCapitalization: TextCapitalization.sentences,
                decoration: _inputDecoration('Expense Title'),
                validator: ExpenseService.validateTitle,
              ),

              const SizedBox(height: 16),

              // Amount (INR)
              FocusAwareTextFormField(
                label: 'Amount (INR)',
                controller: _amountController,
                enabled: !_isSaving,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: _inputDecoration('Amount (INR)', prefixText: '₹ '),
                validator: ExpenseService.validateAmount,
              ),

              const SizedBox(height: 16),

              // Category Dropdown
              DropdownButtonFormField<String>(
                initialValue: _selectedCategory,
                decoration: _inputDecoration('Category'),
                items: kExpenseCategories
                    .map(
                      (category) => DropdownMenuItem<String>(
                        value: category,
                        child: Row(
                          children: [
                            Icon(
                              Expense.iconForCategory(category),
                              size: 18,
                              color: Expense.colorForCategory(category),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              category,
                              style: GoogleFonts.getFont('Manrope'),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                onChanged: _isSaving
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() {
                            _selectedCategory = value;
                          });
                        }
                      },
              ),

              const SizedBox(height: 16),

              // Expense Date Picker
              InkWell(
                onTap: _isSaving ? null : _pickDate,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 20,
                        color: Color(0xFF182B59),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Date',
                              style: GoogleFonts.getFont(
                                'Manrope',
                                fontSize: 12,
                                color: const Color(0xFF374151),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              ExpenseService.formatDate(_selectedDate),
                              style: GoogleFonts.getFont(
                                'Manrope',
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF182B59),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        'Change',
                        style: GoogleFonts.getFont(
                          'Manrope',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF182B59),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 28),

              // Save Button
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveExpense,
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
                          _isEditing ? 'SAVE CHANGES' : 'ADD EXPENSE',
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
