import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'models/expense.dart';
import 'services/expense_service.dart';
import 'widgets/category_pie_chart.dart';
import 'widgets/monthly_bar_chart.dart';
import 'widgets/status_message.dart';

/// Monthly-only MoneyNest analysis screen:
/// A. Monthly Expense Pie Chart (categories, amounts, percentages with blue palette)
/// B. 6-Month Spending Bar Graph with actual Spending Trend Indicator
class AnalysisPage extends StatefulWidget {
  const AnalysisPage({
    super.key,
    required this.expenses,
    required this.isLoading,
    this.errorMessage,
  });

  final List<Expense> expenses;
  final bool isLoading;
  final String? errorMessage;

  @override
  State<AnalysisPage> createState() => _AnalysisPageState();
}

class _AnalysisPageState extends State<AnalysisPage> {
  late DateTime _selectedMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = DateTime(now.year, now.month, 1);
  }

  void _previousMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1, 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final monthExpenses = ExpenseService.filterByMonth(
      widget.expenses,
      _selectedMonth,
    );
    final breakdown = ExpenseService.categoryBreakdown(monthExpenses);
    final sixMonths = ExpenseService.sixMonthTotals(
      widget.expenses,
      _selectedMonth,
    );
    final selectedLabel = ExpenseService.formatMonthYear(_selectedMonth);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Month Selector
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Previous month',
                  onPressed: _previousMonth,
                  icon: const Icon(
                    Icons.chevron_left_rounded,
                    color: Color(0xFF182B59),
                  ),
                ),
                Expanded(
                  child: Text(
                    selectedLabel,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.getFont(
                      'Manrope',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF182B59),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Next month',
                  onPressed: _nextMonth,
                  icon: const Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFF182B59),
                  ),
                ),
              ],
            ),
          ),

          if (widget.errorMessage != null) ...[
            const SizedBox(height: 14),
            StatusMessage(
              type: StatusMessageType.error,
              title: 'Analysis unavailable',
              message: widget.errorMessage!,
            ),
          ],

          if (widget.isLoading) ...[
            const SizedBox(height: 48),
            const Center(
              child: CircularProgressIndicator(color: Color(0xFF182B59)),
            ),
          ] else ...[
            const SizedBox(height: 20),

            // A. Monthly Expense Pie Chart
            Text(
              'Category Breakdown',
              style: GoogleFonts.getFont(
                'Manrope',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF182B59),
              ),
            ),
            const SizedBox(height: 10),
            CategoryPieChart(
              breakdown: breakdown,
              emptyTitle: 'No expenses in $selectedLabel',
              emptyMessage:
                  'Try switching months or add an expense to view category analysis.',
            ),

            const SizedBox(height: 24),

            // B. Monthly Spending Bar Graph (6 calendar months)
            Text(
              '6-Month Spending',
              style: GoogleFonts.getFont(
                'Manrope',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF182B59),
              ),
            ),
            const SizedBox(height: 10),
            MonthlyBarChart(
              monthlyTotals: sixMonths,
              selectedMonth: _selectedMonth,
            ),
          ],
        ],
      ),
    );
  }
}
