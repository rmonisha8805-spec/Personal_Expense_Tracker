import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'expense_form_page.dart';
import 'models/expense.dart';
import 'services/expense_service.dart';
import 'widgets/app_feedback.dart';
import 'services/user_profile_service.dart';
import 'widgets/expense_tile.dart';
import 'widgets/status_message.dart';

/// Displays all saved expenses for the authenticated user grouped by month and year,
/// with Add, Edit, and Delete actions.
class TransactionsPage extends StatelessWidget {
  const TransactionsPage({
    super.key,
    required this.uid,
    required this.expenses,
    required this.isLoading,
    this.errorMessage,
  });

  final String uid;
  final List<Expense> expenses;
  final bool isLoading;
  final String? errorMessage;

  void _openAddExpense(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ExpenseFormPage(uid: uid),
      ),
    );
  }

  void _openEditExpense(BuildContext context, Expense expense) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ExpenseFormPage(
          uid: uid,
          existingExpense: expense,
        ),
      ),
    );
  }

  Future<void> _confirmAndDelete(BuildContext context, Expense expense) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          'Delete Expense?',
          style: GoogleFonts.getFont(
            'Manrope',
            fontWeight: FontWeight.w700,
            color: const Color(0xFF182B59),
          ),
        ),
        content: Text(
          'Are you sure you want to delete "${expense.title}" (${UserProfileService.formatInr(expense.amount)})?',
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
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            child: Text(
              'Delete',
              style: GoogleFonts.getFont(
                'Manrope',
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ExpenseService().deleteExpense(uid: uid, expenseId: expense.id);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppFeedback.snackBar(
          'Expense deleted.',
          type: AppFeedbackType.success,
        ),
      );
    } on FirebaseException catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppFeedback.snackBar(
          'Could not delete expense.',
          type: AppFeedbackType.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalAll = ExpenseService.sumExpenses(expenses);

    // Group by a real calendar-month key so distinct years never collide.
    final Map<DateTime, List<Expense>> groupedExpenses = {};
    for (final expense in expenses) {
      final month = DateTime(expense.date.year, expense.date.month);
      groupedExpenses.putIfAbsent(month, () => []).add(expense);
    }
    final sortedMonths = groupedExpenses.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${expenses.length} Saved Expense${expenses.length == 1 ? '' : 's'}',
                      style: GoogleFonts.getFont(
                        'Manrope',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF182B59),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Total: ${UserProfileService.formatInr(totalAll)}',
                      style: GoogleFonts.getFont(
                        'Manrope',
                        fontSize: 12,
                        color: const Color(0xFF374151),
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _openAddExpense(context),
                icon: const Icon(Icons.add, size: 18),
                label: Text(
                  'Add',
                  style: GoogleFonts.getFont(
                    'Manrope',
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF182B59),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (errorMessage != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: StatusMessage(
              type: StatusMessageType.error,
              title: 'Expenses unavailable',
              message: errorMessage!,
            ),
          ),
        Expanded(
          child: isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFF182B59)),
                )
              : expenses.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(25),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE5E7EB),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                  Icons.receipt_long_outlined,
                                  size: 34,
                                  color: Color(0xFF182B59),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No expenses saved yet',
                                style: GoogleFonts.getFont(
                                  'Manrope',
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF182B59),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Tap Add to record your first expense and start tracking your spending.',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.getFont(
                                  'Manrope',
                                  fontSize: 13,
                                  color: const Color(0xFF374151),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                      itemCount: sortedMonths.length,
                      itemBuilder: (context, monthIndex) {
                        final month = sortedMonths[monthIndex];
                        final monthLabel = ExpenseService.formatMonthYear(month);
                        final monthExpenses = groupedExpenses[month]!
                          ..sort((a, b) => b.date.compareTo(a.date));

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(
                                top: 12,
                                bottom: 8,
                              ),
                              child: Text(
                                monthLabel,
                                style: GoogleFonts.getFont(
                                  'Manrope',
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF182B59),
                                ),
                              ),
                            ),
                            ...monthExpenses.map(
                              (expense) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: ExpenseTile(
                                  expense: expense,
                                  onEdit: () =>
                                      _openEditExpense(context, expense),
                                  onDelete: () =>
                                      _confirmAndDelete(context, expense),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
        ),
      ],
    );
  }
}
