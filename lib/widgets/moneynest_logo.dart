import 'package:material_ui/material_ui.dart';

/// Original MoneyNest geometric growth mark, drawn as scalable vector paths.
class MoneyNestLogo extends StatelessWidget {
  const MoneyNestLogo({
    super.key,
    this.size = 108,
    this.onDarkBackground = false,
  });

  final double size;
  final bool onDarkBackground;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: _MoneyNestLogoPainter(onDarkBackground: onDarkBackground),
      );
}

class _MoneyNestLogoPainter extends CustomPainter {
  const _MoneyNestLogoPainter({required this.onDarkBackground});

  final bool onDarkBackground;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 100;
    final base = onDarkBackground
        ? const Color(0xFFE5E7EB)
        : const Color(0xFF182B59);
    final accent = onDarkBackground
        ? const Color(0xFF93C5FD)
        : const Color(0xFF3B82F6);

    final outline = Paint()
      ..color = base
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.2 * scale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Stable, open nest shape: a geometric enclosure that stays distinct
    // from the usual wallet and coin silhouettes.
    final nest = Path()
      ..moveTo(34 * scale, 17 * scale)
      ..lineTo(21 * scale, 27 * scale)
      ..lineTo(17 * scale, 44 * scale)
      ..lineTo(17 * scale, 61 * scale)
      ..cubicTo(17 * scale, 73 * scale, 31 * scale, 84 * scale, 47 * scale, 86 * scale)
      ..cubicTo(62 * scale, 88 * scale, 80 * scale, 77 * scale, 83 * scale, 64 * scale)
      ..lineTo(83 * scale, 42 * scale);
    canvas.drawPath(nest, outline);

    // Three rising pillars and an upward route form a compact progress mark.
    final barPaint = Paint()
      ..color = accent
      ..style = PaintingStyle.fill;
    final bars = [
      Rect.fromLTWH(29 * scale, 58 * scale, 9 * scale, 13 * scale),
      Rect.fromLTWH(45 * scale, 48 * scale, 9 * scale, 23 * scale),
      Rect.fromLTWH(61 * scale, 37 * scale, 9 * scale, 34 * scale),
    ];
    for (final rect in bars) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(3 * scale)),
        barPaint,
      );
    }

    final rise = Paint()
      ..color = base
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5 * scale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final arrow = Path()
      ..moveTo(31 * scale, 51 * scale)
      ..lineTo(48 * scale, 39 * scale)
      ..lineTo(59 * scale, 43 * scale)
      ..lineTo(76 * scale, 25 * scale)
      ..lineTo(67 * scale, 26 * scale)
      ..moveTo(76 * scale, 25 * scale)
      ..lineTo(77 * scale, 34 * scale);
    canvas.drawPath(arrow, rise);
  }

  @override
  bool shouldRepaint(covariant _MoneyNestLogoPainter oldDelegate) =>
      oldDelegate.onDarkBackground != onDarkBackground;
}
