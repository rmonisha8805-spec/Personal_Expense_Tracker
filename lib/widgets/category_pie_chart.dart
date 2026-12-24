import 'dart:math' as math;

import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../models/expense.dart';
import '../services/expense_service.dart';
import '../services/user_profile_service.dart';

/// Zero-dependency CustomPainter donut/pie chart displaying category-wise
/// expenses with names, INR amounts, and percentages.
class CategoryPieChart extends StatelessWidget {
  const CategoryPieChart({
    super.key,
    required this.breakdown,
    required this.emptyTitle,
    required this.emptyMessage,
    this.showFullLegend = true,
  });

  final List<CategoryTotal> breakdown;
  final String emptyTitle;
  final String emptyMessage;
  final bool showFullLegend;

  @override
  Widget build(BuildContext context) {
    if (breakdown.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFE5E7EB),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.pie_chart_outline,
                size: 32,
                color: Color(0xFF182B59),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              emptyTitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.getFont(
                'Manrope',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF182B59),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              emptyMessage,
              textAlign: TextAlign.center,
              style: GoogleFonts.getFont(
                'Manrope',
                fontSize: 13,
                color: const Color(0xFF374151),
              ),
            ),
          ],
        ),
      );
    }

    final totalAmount = breakdown.fold<double>(
      0,
      (sum, item) => sum + item.amount,
    );
    final legendItems =
        showFullLegend ? breakdown : breakdown.take(6).toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          SizedBox(
            width: 190,
            height: 190,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(190, 190),
                  painter: _PieChartPainter(breakdown: breakdown),
                ),
                Padding(
                  padding: const EdgeInsets.all(36),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Total',
                        style: GoogleFonts.getFont(
                          'Manrope',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF374151),
                        ),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          UserProfileService.formatInr(totalAmount),
                          style: GoogleFonts.getFont(
                            'Manrope',
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF182B59),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Column(
            children: legendItems.map((item) {
              final color = Expense.colorForCategory(item.category);
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        item.category,
                        style: GoogleFonts.getFont(
                          'Manrope',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF182B59),
                        ),
                      ),
                    ),
                    Text(
                      UserProfileService.formatInr(item.amount),
                      style: GoogleFonts.getFont(
                        'Manrope',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF182B59),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 48,
                      child: Text(
                        '${item.percentage.toStringAsFixed(1)}%',
                        textAlign: TextAlign.right,
                        style: GoogleFonts.getFont(
                          'Manrope',
                          fontSize: 12,
                          color: const Color(0xFF374151),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _PieChartPainter extends CustomPainter {
  const _PieChartPainter({required this.breakdown});

  final List<CategoryTotal> breakdown;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    const strokeWidth = 28.0;
    final rect = Rect.fromCircle(
      center: center,
      radius: radius - strokeWidth / 2,
    );

    final total = breakdown.fold<double>(0, (sum, item) => sum + item.amount);
    if (total <= 0) return;

    // Slight gap between slices when multiple categories are present.
    final gapRadians = breakdown.length > 1 ? 0.03 : 0.0;
    var startAngle = -math.pi / 2;

    for (final item in breakdown) {
      final sweepAngle = (item.amount / total) * (2 * math.pi);
      final visibleSweep = math.max(0.0, sweepAngle - gapRadians);
      final paint = Paint()
        ..color = Expense.colorForCategory(item.category)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(
        rect,
        startAngle + gapRadians / 2,
        visibleSweep,
        false,
        paint,
      );
      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _PieChartPainter oldDelegate) {
    if (oldDelegate.breakdown.length != breakdown.length) return true;
    for (var i = 0; i < breakdown.length; i++) {
      if (oldDelegate.breakdown[i].category != breakdown[i].category ||
          oldDelegate.breakdown[i].amount != breakdown[i].amount) {
        return true;
      }
    }
    return false;
  }
}
