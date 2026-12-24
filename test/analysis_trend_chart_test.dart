import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_expense_tracker/analysis_page.dart';
import 'package:personal_expense_tracker/services/expense_service.dart';
import 'package:personal_expense_tracker/widgets/monthly_bar_chart.dart';

void main() {
  testWidgets('analysis keeps the bars, removes the spending alert, and updates',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final currentMonth = DateTime.now();
    final totals = List<MonthlyTotal>.generate(6, (index) {
      final month = DateTime(currentMonth.year, currentMonth.month - 5 + index);
      final amounts = [0.0, 1200.0, 300.0, 900.0, 0.0, 600.0];
      return MonthlyTotal(month: month, total: amounts[index]);
    });

    Widget buildChart(List<MonthlyTotal> monthlyTotals) => MaterialApp(
          home: Scaffold(
            body: MonthlyBarChart(
              monthlyTotals: monthlyTotals,
              selectedMonth: DateTime(currentMonth.year, currentMonth.month),
            ),
          ),
        );

    await tester.pumpWidget(buildChart(totals));
    await tester.pump();
    expect(find.byType(MonthlyBarChart), findsOneWidget);
    expect(tester.takeException(), isNull);
    final chartPaint = find.descendant(
      of: find.byType(MonthlyBarChart),
      matching: find.byType(CustomPaint),
    );
    final originalPainter = tester.widget<CustomPaint>(chartPaint.first).painter!;

    final updatedTotals = [...totals];
    updatedTotals[5] = MonthlyTotal(
      month: totals[5].month,
      total: 1500,
    );
    await tester.pumpWidget(buildChart(updatedTotals));
    await tester.pump();

    final updatedChartPaint = find.descendant(
      of: find.byType(MonthlyBarChart),
      matching: find.byType(CustomPaint),
    );
    final updatedPainter =
        tester.widget<CustomPaint>(updatedChartPaint.first).painter!;
    expect(updatedPainter.shouldRepaint(originalPainter), isTrue);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AnalysisPage(expenses: [], isLoading: false),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('6-Month Spending'), findsOneWidget);
    expect(find.text('Spending Increased'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
