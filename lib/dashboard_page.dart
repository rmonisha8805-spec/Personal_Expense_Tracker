import 'dart:io';

import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'expense_form_page.dart';
import 'models/expense.dart';
import 'services/expense_service.dart';
import 'services/user_profile_service.dart';
import 'widgets/app_feedback.dart';
import 'widgets/category_pie_chart.dart';
import 'widgets/edit_income_dialog.dart';
import 'widgets/summary_card.dart';

/// Main MoneyNest Dashboard showing current calendar month Available Balance,
/// Monthly Income (highlighted), Current Month Total Expenses, category pie chart,
/// and Add Expense action (Recent Transactions removed).
class DashboardPage extends StatelessWidget {
  const DashboardPage({
    super.key,
    required this.uid,
    required this.fullName,
    this.localProfilePhotoPath,
    required this.monthlyIncome,
    required this.expenses,
    required this.isLoadingExpenses,
    this.expensesError,
  });

  final String uid;
  final String fullName;
  final String? localProfilePhotoPath;
  final double monthlyIncome;
  final List<Expense> expenses;
  final bool isLoadingExpenses;
  final String? expensesError;

  Future<void> _editIncome(BuildContext context) async {
    final updated = await showEditIncomeDialog(
      context: context,
      uid: uid,
      currentIncome: monthlyIncome,
    );

    if (updated && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        AppFeedback.snackBar(
          'Monthly income updated.',
          type: AppFeedbackType.success,
        ),
      );
    }
  }

  void _openAddExpense(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => ExpenseFormPage(uid: uid)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final firstName = fullName.trim().split(RegExp(r'\s+')).first;
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month, 1);
    final monthExpenses = ExpenseService.filterByMonth(expenses, currentMonth);
    final totalExpenses = ExpenseService.sumExpenses(monthExpenses);
    final availableBalance = monthlyIncome - totalExpenses;
    final categoryBreakdown = ExpenseService.categoryBreakdown(monthExpenses);
    final monthLabel = ExpenseService.formatMonthYear(currentMonth);
    final expenseCountText = monthExpenses.isEmpty
        ? 'No expenses recorded in $monthLabel.'
        : '${monthExpenses.length} expense${monthExpenses.length == 1 ? '' : 's'} in $monthLabel.';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Welcome message with the signed-in user's profile avatar.
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: const Color(0xFF182B59),
                child:
                    localProfilePhotoPath == null ||
                        localProfilePhotoPath!.isEmpty
                    ? Text(
                        firstName.isNotEmpty ? firstName[0].toUpperCase() : 'M',
                        style: GoogleFonts.getFont(
                          'Manrope',
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      )
                    : ClipOval(
                        child: Image.file(
                          File(localProfilePhotoPath!),
                          width: 48,
                          height: 48,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Center(
                            child: Text(
                              firstName.isNotEmpty
                                  ? firstName[0].toUpperCase()
                                  : 'M',
                              style: GoogleFonts.getFont(
                                'Manrope',
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome back, $firstName!',
                      style: GoogleFonts.getFont(
                        'Manrope',
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF182B59),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$monthLabel Overview',
                      style: GoogleFonts.getFont(
                        'Manrope',
                        fontSize: 14,
                        color: const Color(0xFF374151),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (expensesError != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Text(
                expensesError!,
                style: GoogleFonts.getFont(
                  'Manrope',
                  fontSize: 12,
                  color: Colors.red.shade900,
                ),
              ),
            ),
          ],

          const SizedBox(height: 20),

          // Income is primary; the existing monthly income minus expenses
          // calculation remains available as the secondary savings figure.
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF182B59),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Monthly Income',
                        style: GoogleFonts.getFont(
                          'Manrope',
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFFE5E7EB),
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _editIncome(context),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(48, 48),
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 17),
                      label: Text(
                        'Edit',
                        style: GoogleFonts.getFont(
                          'Manrope',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                SizedBox(
                  width: double.infinity,
                  child: FittedBox(
                    alignment: Alignment.centerLeft,
                    fit: BoxFit.scaleDown,
                    child: Text(
                      UserProfileService.formatInr(monthlyIncome),
                      style: GoogleFonts.getFont(
                        'Manrope',
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Divider(color: const Color(0xFFE5E7EB).withValues(alpha: 0.25)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Savings',
                            style: GoogleFonts.getFont(
                              'Manrope',
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFFD5DEEF),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Income less expenses · $monthLabel',
                            style: GoogleFonts.getFont(
                              'Manrope',
                              fontSize: 11,
                              color: const Color(0xFFD5DEEF),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: FittedBox(
                        alignment: Alignment.centerRight,
                        fit: BoxFit.scaleDown,
                        child: Text(
                          UserProfileService.formatInr(availableBalance),
                          textAlign: TextAlign.right,
                          style: GoogleFonts.getFont(
                            'Manrope',
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFE5E7EB),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Total Expenses Card (current calendar month)
          SummaryCard(
            title: 'Current Month Expenses',
            amountText: UserProfileService.formatInr(totalExpenses),
            icon: Icons.trending_down_rounded,
            subtitle: expenseCountText,
          ),

          const SizedBox(height: 16),

          // Add Expense Action
          SizedBox(
            height: 50,
            child: ElevatedButton.icon(
              onPressed: () => _openAddExpense(context),
              icon: const Icon(Icons.add),
              label: Text(
                'ADD EXPENSE',
                style: GoogleFonts.getFont(
                  'Manrope',
                  fontSize: 15,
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
          ),

          const SizedBox(height: 24),

          // Current Month Expense Category Pie Chart
          Text(
            'Expense Breakdown ($monthLabel)',
            style: GoogleFonts.getFont(
              'Manrope',
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF182B59),
            ),
          ),
          const SizedBox(height: 12),
          if (isLoadingExpenses)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(color: Color(0xFF182B59)),
              ),
            )
          else
            CategoryPieChart(
              breakdown: categoryBreakdown,
              emptyTitle: 'No expenses this month',
              emptyMessage:
                  'Add an expense to see your $monthLabel category breakdown.',
              showFullLegend: false,
            ),
        ],
      ),
    );
  }
}
