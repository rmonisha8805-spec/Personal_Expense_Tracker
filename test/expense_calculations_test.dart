import 'package:flutter_test/flutter_test.dart';
import 'package:personal_expense_tracker/models/expense.dart';
import 'package:personal_expense_tracker/services/expense_service.dart';
import 'package:personal_expense_tracker/services/user_profile_service.dart';

Expense _makeExpense({
  required String id,
  required double amount,
  required String category,
  required DateTime date,
}) {
  return Expense(
    id: id,
    title: 'Test $id',
    amount: amount,
    category: category,
    date: date,
    createdAt: date,
  );
}

void main() {
  group('ExpenseService monthly calculations', () {
    final expenses = [
      _makeExpense(
        id: '1',
        amount: 500,
        category: 'Food',
        date: DateTime(2026, 12, 1),
      ),
      _makeExpense(
        id: '2',
        amount: 1500,
        category: 'Rent',
        date: DateTime(2026, 12, 31),
      ),
      _makeExpense(
        id: '3',
        amount: 1000,
        category: 'Groceries',
        date: DateTime(2026, 11, 15),
      ),
    ];

    test('filterByMonth includes 1st to last day of calendar month only', () {
      final dec = ExpenseService.filterByMonth(expenses, DateTime(2026, 12, 1));
      expect(dec.map((e) => e.id).toList(), ['1', '2']);
      expect(ExpenseService.sumExpenses(dec), 2000);
    });

    test('categoryBreakdown sorts descending and computes percentages', () {
      final dec = ExpenseService.filterByMonth(expenses, DateTime(2026, 12, 1));
      final breakdown = ExpenseService.categoryBreakdown(dec);
      expect(breakdown.length, 2);
      expect(breakdown[0].category, 'Rent');
      expect(breakdown[0].amount, 1500);
      expect(breakdown[0].percentage, closeTo(75.0, 0.01));
      expect(breakdown[1].category, 'Food');
      expect(breakdown[1].percentage, closeTo(25.0, 0.01));
    });

    test('sixMonthTotals returns 6 consecutive calendar months', () {
      final totals =
          ExpenseService.sixMonthTotals(expenses, DateTime(2026, 12, 1));
      expect(totals.length, 6);
      expect(totals.first.month, DateTime(2026, 7, 1));
      expect(totals.last.month, DateTime(2026, 12, 1));
      expect(totals[4].total, 1000); // Nov 2026
      expect(totals[5].total, 2000); // Dec 2026
      expect(totals[0].total, 0); // Empty month
    });

    test('compareWithPreviousMonth handles normal increase and zero prev', () {
      final decComp = ExpenseService.compareWithPreviousMonth(
        expenses,
        DateTime(2026, 12, 1),
      );
      expect(decComp.selectedTotal, 2000);
      expect(decComp.previousTotal, 1000);
      expect(decComp.difference, 1000);
      expect(decComp.percentChange, closeTo(100.0, 0.01));

      final novComp = ExpenseService.compareWithPreviousMonth(
        expenses,
        DateTime(2026, 11, 1),
      );
      expect(novComp.selectedTotal, 1000);
      expect(novComp.previousTotal, 0);
      expect(novComp.difference, 1000);
      expect(novComp.percentChange, isNull); // Avoids division by zero

      final augComp = ExpenseService.compareWithPreviousMonth(
        expenses,
        DateTime(2026, 8, 1),
      );
      expect(augComp.difference, 0);
      expect(augComp.percentChange, 0);
    });
  });

  group('UserProfileService.formatInr', () {
    test('formats zero, thousands, lakhs, and negative amounts', () {
      expect(UserProfileService.formatInr(0), '₹0.00');
      expect(UserProfileService.formatInr(45000), '₹45,000.00');
      expect(UserProfileService.formatInr(125000.5), '₹1,25,000.50');
      expect(UserProfileService.formatInr(-500), '-₹500.00');
    });
  });
}
