import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/expense.dart';
import 'user_profile_service.dart';

/// Maximum allowed single expense amount (₹100,000,000).
/// Keep in sync with firestore.rules.
const double kMaxExpenseAmount = 100000000;

/// Aggregated spending total and percentage for a single expense category.
class CategoryTotal {
  const CategoryTotal({
    required this.category,
    required this.amount,
    required this.percentage,
  });

  final String category;
  final double amount;
  final double percentage;
}

/// Aggregated expense total for a calendar month.
class MonthlyTotal {
  const MonthlyTotal({
    required this.month,
    required this.total,
  });

  /// Normalized to the 1st day of the calendar month.
  final DateTime month;
  final double total;
}

/// Comparison result between the selected calendar month and previous month.
class MonthComparison {
  const MonthComparison({
    required this.selectedTotal,
    required this.previousTotal,
    required this.difference,
    required this.percentChange,
  });

  final double selectedTotal;
  final double previousTotal;

  /// `selectedTotal - previousTotal`
  final double difference;

  /// `null` when `previousTotal == 0 && selectedTotal > 0` (avoids division by 0).
  final double? percentChange;
}

/// Handles Firestore CRUD for `users/{uid}/expenses` and provides pure Dart
/// helpers for monthly filtering, category breakdowns, bar graphs, and
/// month-over-month comparisons.
class ExpenseService {
  ExpenseService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _expensesCollection(String uid) {
    return _firestore.collection('users').doc(uid).collection('expenses');
  }

  /// Streams all saved expenses for [uid], sorted newest date first.
  Stream<List<Expense>> expensesStream(String uid) {
    return _expensesCollection(uid)
        .orderBy('date', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map(Expense.fromFirestore).toList(),
        );
  }

  /// Adds a new expense document under `users/{uid}/expenses`.
  Future<void> addExpense({
    required String uid,
    required String title,
    required double amount,
    required String category,
    required DateTime date,
  }) {
    final normalizedDate = DateTime(date.year, date.month, date.day);

    return _expensesCollection(uid).add({
      'title': title.trim(),
      'amount': amount,
      'category': category,
      'date': Timestamp.fromDate(normalizedDate),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Updates an existing expense document while preserving its `createdAt`.
  Future<void> updateExpense({
    required String uid,
    required String expenseId,
    required String title,
    required double amount,
    required String category,
    required DateTime date,
  }) {
    final normalizedDate = DateTime(date.year, date.month, date.day);

    return _expensesCollection(uid).doc(expenseId).update({
      'title': title.trim(),
      'amount': amount,
      'category': category,
      'date': Timestamp.fromDate(normalizedDate),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Deletes an expense document belonging to [uid].
  Future<void> deleteExpense({
    required String uid,
    required String expenseId,
  }) {
    return _expensesCollection(uid).doc(expenseId).delete();
  }

  // ---------------------------------------------------------------------------
  // Pure Validation & Formatting Helpers
  // ---------------------------------------------------------------------------

  static String? validateTitle(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Please enter an expense title';
    }
    if (text.length > 60) {
      return 'Title cannot exceed 60 characters';
    }
    return null;
  }

  static String? validateAmount(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Please enter an amount';
    }
    final parsed = UserProfileService.parseIncomeInput(text);
    if (parsed == null) {
      return 'Enter a valid amount (up to 2 decimal places)';
    }
    if (parsed <= 0) {
      return 'Amount must be greater than ₹0';
    }
    if (parsed > kMaxExpenseAmount) {
      return 'Amount cannot exceed ${UserProfileService.formatInr(kMaxExpenseAmount)}';
    }
    return null;
  }

  static const List<String> _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> _shortMonthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String formatMonthYear(DateTime date) {
    return '${_monthNames[date.month - 1]} ${date.year}';
  }

  static String formatShortMonth(DateTime date) {
    return _shortMonthNames[date.month - 1];
  }

  static String formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    return '$day ${_shortMonthNames[date.month - 1]} ${date.year}';
  }

  // ---------------------------------------------------------------------------
  // Pure Monthly Calculation Helpers
  // ---------------------------------------------------------------------------

  /// Returns only expenses whose local calendar date falls in [month] (1st..last day).
  static List<Expense> filterByMonth(List<Expense> expenses, DateTime month) {
    return expenses
        .where(
          (expense) =>
              expense.date.year == month.year &&
              expense.date.month == month.month,
        )
        .toList();
  }

  /// Sums the amounts of the given expenses.
  static double sumExpenses(Iterable<Expense> expenses) {
    var total = 0.0;
    for (final expense in expenses) {
      total += expense.amount;
    }
    return total;
  }

  /// Groups expenses by category, sorts highest spending first, and computes
  /// each category's percentage share of the total.
  static List<CategoryTotal> categoryBreakdown(List<Expense> expenses) {
    final total = sumExpenses(expenses);
    if (total <= 0) return const [];

    final totalsByCategory = <String, double>{};
    for (final expense in expenses) {
      totalsByCategory[expense.category] =
          (totalsByCategory[expense.category] ?? 0) + expense.amount;
    }

    final breakdown = totalsByCategory.entries
        .map(
          (entry) => CategoryTotal(
            category: entry.key,
            amount: entry.value,
            percentage: (entry.value / total) * 100,
          ),
        )
        .toList();

    breakdown.sort((a, b) => b.amount.compareTo(a.amount));
    return breakdown;
  }

  /// Returns totals for 6 consecutive calendar months ending on [endMonth].
  static List<MonthlyTotal> sixMonthTotals(
    List<Expense> allExpenses,
    DateTime endMonth,
  ) {
    final results = <MonthlyTotal>[];
    for (var offset = 5; offset >= 0; offset--) {
      final month = DateTime(endMonth.year, endMonth.month - offset, 1);
      final monthExpenses = filterByMonth(allExpenses, month);
      results.add(
        MonthlyTotal(
          month: month,
          total: sumExpenses(monthExpenses),
        ),
      );
    }
    return results;
  }

  /// Compares [selectedMonth] against the immediately preceding calendar month.
  static MonthComparison compareWithPreviousMonth(
    List<Expense> allExpenses,
    DateTime selectedMonth,
  ) {
    final currentMonth = DateTime(selectedMonth.year, selectedMonth.month, 1);
    final previousMonth =
        DateTime(selectedMonth.year, selectedMonth.month - 1, 1);

    final selectedTotal = sumExpenses(filterByMonth(allExpenses, currentMonth));
    final previousTotal =
        sumExpenses(filterByMonth(allExpenses, previousMonth));
    final difference = selectedTotal - previousTotal;

    final double? percentChange;
    if (previousTotal == 0) {
      percentChange = selectedTotal == 0 ? 0.0 : null;
    } else {
      percentChange = (difference / previousTotal) * 100;
    }

    return MonthComparison(
      selectedTotal: selectedTotal,
      previousTotal: previousTotal,
      difference: difference,
      percentChange: percentChange,
    );
  }
}
