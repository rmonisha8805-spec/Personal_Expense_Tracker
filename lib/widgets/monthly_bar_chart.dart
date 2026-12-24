import 'dart:math' as math;

import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../services/expense_service.dart';

/// Zero-dependency CustomPainter bar graph comparing monthly expense totals
/// across six consecutive calendar months.
class MonthlyBarChart extends StatelessWidget {
  const MonthlyBarChart({
    super.key,
    required this.monthlyTotals,
    required this.selectedMonth,
  });

  final List<MonthlyTotal> monthlyTotals;
  final DateTime selectedMonth;

  static String _compactInr(double amount) {
    if (amount == 0) return '₹0';
    if (amount >= 10000000) {
      return '₹${(amount / 10000000).toStringAsFixed(1)}Cr';
    }
    if (amount >= 100000) {
      return '₹${(amount / 100000).toStringAsFixed(1)}L';
    }
    if (amount >= 1000) {
      return '₹${(amount / 1000).toStringAsFixed(1)}k';
    }
    return '₹${amount.toStringAsFixed(0)}';
  }

  @override
  Widget build(BuildContext context) {
    final maxTotal = monthlyTotals.fold<double>(
      0,
      (maxVal, item) => math.max(maxVal, item.total),
    );
    final selectedIndex = monthlyTotals.indexWhere(
      (item) =>
          item.month.year == selectedMonth.year &&
          item.month.month == selectedMonth.month,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 210,
            child: CustomPaint(
              painter: _BarChartPainter(
                monthlyTotals: monthlyTotals,
                maxTotal: maxTotal,
                selectedIndex: selectedIndex,
              ),
              child: const SizedBox.expand(),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: monthlyTotals.map((item) {
              final isSelected =
                  item.month.year == selectedMonth.year &&
                  item.month.month == selectedMonth.month;
              return Expanded(
                child: Column(
                  children: [
                    Text(
                      _compactInr(item.total),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.getFont(
                        'Manrope',
                        fontSize: 10,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? const Color(0xFF182B59)
                            : const Color(0xFF374151),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ExpenseService.formatShortMonth(item.month),
                      style: GoogleFonts.getFont(
                        'Manrope',
                        fontSize: 11,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? const Color(0xFF182B59)
                            : const Color(0xFF374151),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          if (maxTotal == 0) ...[
            const SizedBox(height: 12),
            Text(
              'No expenses recorded across these 6 months yet.',
              textAlign: TextAlign.center,
              style: GoogleFonts.getFont(
                'Manrope',
                fontSize: 12,
                color: const Color(0xFF374151),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BarChartPainter extends CustomPainter {
  const _BarChartPainter({
    required this.monthlyTotals,
    required this.maxTotal,
    required this.selectedIndex,
  });

  final List<MonthlyTotal> monthlyTotals;
  final double maxTotal;
  final int selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (monthlyTotals.isEmpty) return;

    const topPadding = 12.0;
    const bottomPadding = 6.0;
    final chartHeight = size.height - topPadding - bottomPadding;
    const trendLaneHeight = 34.0;
    const gapBelowTrend = 12.0;
    final barTop = topPadding + trendLaneHeight + gapBelowTrend;
    final barAreaHeight = chartHeight - trendLaneHeight - gapBelowTrend;

    // Subtle horizontal grid lines
    final gridPaint = Paint()
      ..color = const Color(0xFFE5E7EB)
      ..strokeWidth = 1;
    for (var step = 0; step <= 3; step++) {
      final y = topPadding + (chartHeight / 3) * step;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final slotWidth = size.width / monthlyTotals.length;
    final barWidth = math.min(34.0, slotWidth * 0.56);

    for (var i = 0; i < monthlyTotals.length; i++) {
      final item = monthlyTotals[i];
      final ratio = maxTotal > 0 ? (item.total / maxTotal) : 0.0;
      final barHeight = item.total > 0
          ? math.max(6.0, ratio * barAreaHeight)
          : 3.0;
      final left = i * slotWidth + (slotWidth - barWidth) / 2;
      final top = barTop + barAreaHeight - barHeight;
      final rect = RRect.fromRectAndCorners(
        Rect.fromLTWH(left, top, barWidth, barHeight),
        topLeft: const Radius.circular(6),
        topRight: const Radius.circular(6),
      );

      final barPaint = Paint()
        ..color = item.total == 0
            ? const Color(0xFFE5E7EB)
            : (i == selectedIndex
                  ? const Color(0xFF182B59)
                  : const Color(0xFF64748B));

      canvas.drawRRect(rect, barPaint);
    }

    _drawTrendLine(canvas, slotWidth, barWidth, barTop, barAreaHeight);
  }

  void _drawTrendLine(
    Canvas canvas,
    double slotWidth,
    double barWidth,
    double barTop,
    double barAreaHeight,
  ) {
    if (monthlyTotals.length < 2 || maxTotal <= 0) return;

    const clearGap = 10.0;
    final halfBarWidth = barWidth / 2;
    final trendY = List<double>.generate(monthlyTotals.length, (index) {
      final total = monthlyTotals[index].total;
      final ratio = (total / maxTotal).clamp(0.0, 1.0).toDouble();
      final barHeight = total > 0 ? math.max(6.0, ratio * barAreaHeight) : 3.0;
      return barTop + barAreaHeight - barHeight - clearGap;
    });
    final centerX = List<double>.generate(
      monthlyTotals.length,
      (index) => slotWidth * (index + 0.5),
    );

    // Track each real bar top and use only the clear spaces between bars for
    // the data transitions. This keeps the curve attached to the chart while
    // preserving an unobstructed gap around every bar.
    final finalIndex = monthlyTotals.length - 1;
    final arrowLength = math.min(7.0, (slotWidth - barWidth) * 0.3);
    final arrowClearance = arrowLength + 2.0;
    final path = Path()..moveTo(centerX.first, trendY.first);
    var finalTangent = Offset(slotWidth, 0);
    var finalPoint = Offset(centerX.last, trendY.last);

    for (var index = 0; index < finalIndex; index++) {
      final startX = centerX[index] + halfBarWidth;
      path.lineTo(startX, trendY[index]);

      final isFinalSegment = index == finalIndex - 1;
      final endX = isFinalSegment
          ? centerX[index + 1] - halfBarWidth - arrowClearance
          : centerX[index + 1] - halfBarWidth;
      final startY = trendY[index];
      final endY = trendY[index + 1];
      final dx = endX - startX;
      if (dx <= 0) continue;

      final deltaY = endY - startY;
      final control1 = Offset(startX + dx / 3, startY);
      final control2 = Offset(
        endX - dx / 3,
        isFinalSegment ? endY - deltaY * 0.18 : endY,
      );
      path.cubicTo(
        control1.dx,
        control1.dy,
        control2.dx,
        control2.dy,
        endX,
        endY,
      );
      if (isFinalSegment) {
        finalPoint = Offset(endX, endY);
        finalTangent = Offset(endX - control2.dx, endY - control2.dy);
      } else {
        path.lineTo(centerX[index + 1] + halfBarWidth, endY);
      }
    }

    final haloPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final trendPaint = Paint()
      ..color = const Color(0xFF7895E8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, haloPaint);
    canvas.drawPath(path, trendPaint);

    final end = finalPoint;
    var tangent = finalTangent;
    if (tangent.distance == 0) tangent = Offset(slotWidth, 0);
    final direction = tangent / tangent.distance;
    final perpendicular = Offset(-direction.dy, direction.dx);
    final arrowHalfWidth = arrowLength * 0.36;
    final arrowBase = end - direction * arrowLength;
    final arrowPath = Path()
      ..moveTo(end.dx, end.dy)
      ..lineTo(
        arrowBase.dx + perpendicular.dx * arrowHalfWidth,
        arrowBase.dy + perpendicular.dy * arrowHalfWidth,
      )
      ..lineTo(
        arrowBase.dx - perpendicular.dx * arrowHalfWidth,
        arrowBase.dy - perpendicular.dy * arrowHalfWidth,
      )
      ..close();

    final arrowHaloPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.96)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.4
      ..strokeJoin = StrokeJoin.round;
    final arrowPaint = Paint()
      ..color = const Color(0xFF7895E8)
      ..style = PaintingStyle.fill
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(arrowPath, arrowHaloPaint);
    canvas.drawPath(arrowPath, arrowPaint);
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter oldDelegate) {
    if (oldDelegate.maxTotal != maxTotal ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.monthlyTotals.length != monthlyTotals.length) {
      return true;
    }
    for (var i = 0; i < monthlyTotals.length; i++) {
      if (oldDelegate.monthlyTotals[i].total != monthlyTotals[i].total ||
          oldDelegate.monthlyTotals[i].month != monthlyTotals[i].month) {
        return true;
      }
    }
    return false;
  }
}
