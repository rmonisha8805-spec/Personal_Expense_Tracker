import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_expense_tracker/dashboard_page.dart';
import 'package:personal_expense_tracker/models/expense.dart';

void main() {
  testWidgets('dashboard emphasizes income and keeps savings in the blue card',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final today = DateTime.now();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DashboardPage(
            uid: 'test-uid',
            fullName: 'Test User',
            monthlyIncome: 45000,
            expenses: [
              Expense(
                id: 'expense-1',
                title: 'Test expense',
                amount: 500,
                category: 'Food',
                date: today,
                createdAt: today,
              ),
            ],
            isLoadingExpenses: false,
          ),
        ),
      ),
    );

    final incomeHeading = tester.widget<Text>(find.text('Monthly Income'));
    expect(incomeHeading.style?.fontSize, 18);
    expect(incomeHeading.style?.fontWeight, FontWeight.w800);
    expect(find.text('₹45,000.00'), findsOneWidget);
    expect(find.text('Savings'), findsOneWidget);
    expect(find.text('₹44,500.00'), findsOneWidget);
    final expensesHeading =
        tester.widget<Text>(find.text('Current Month Expenses'));
    expect(expensesHeading.style?.fontSize, 13);
    expect(expensesHeading.style?.fontWeight, FontWeight.w700);
    final savingsHeading = tester.widget<Text>(find.text('Savings'));
    expect(savingsHeading.style?.fontSize, 13);
    expect(savingsHeading.style?.fontWeight, FontWeight.w600);
    expect(find.text('Edit'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
