import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

enum StatusMessageType { error, success, warning, info }

/// Reusable MoneyNest status message widget for consistent display of
/// Error, Success, Warning, and Information states.
class StatusMessage extends StatelessWidget {
  const StatusMessage({
    super.key,
    required this.type,
    required this.title,
    required this.message,
  });

  final StatusMessageType type;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final Color bgColor;
    final Color borderColor;
    final Color textColor;
    final IconData iconData;

    switch (type) {
      case StatusMessageType.error:
        bgColor = Colors.red.shade50;
        borderColor = Colors.red.shade200;
        textColor = Colors.red.shade900;
        iconData = Icons.error_outline_rounded;
        break;
      case StatusMessageType.success:
        bgColor = Colors.green.shade50;
        borderColor = Colors.green.shade200;
        textColor = Colors.green.shade900;
        iconData = Icons.check_circle_outline_rounded;
        break;
      case StatusMessageType.warning:
        bgColor = Colors.amber.shade50;
        borderColor = Colors.amber.shade300;
        textColor = Colors.amber.shade900;
        iconData = Icons.warning_amber_rounded;
        break;
      case StatusMessageType.info:
        bgColor = Colors.blue.shade50;
        borderColor = Colors.blue.shade200;
        textColor = Colors.blue.shade900;
        iconData = Icons.info_outline_rounded;
        break;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(iconData, color: textColor, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.getFont(
                    'Manrope',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: GoogleFonts.getFont(
                    'Manrope',
                    fontSize: 13,
                    color: textColor,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
