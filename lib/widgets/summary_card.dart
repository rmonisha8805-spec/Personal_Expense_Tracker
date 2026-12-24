import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Reusable MoneyNest summary card used for metrics such as
/// Monthly Income and Total Expenses on the Dashboard.
class SummaryCard extends StatelessWidget {
  const SummaryCard({
    super.key,
    required this.title,
    required this.amountText,
    required this.icon,
    this.subtitle,
    this.onEdit,
    this.isHighlighted = false,
  });

  final String title;
  final String amountText;
  final IconData icon;
  final String? subtitle;
  final VoidCallback? onEdit;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isHighlighted ? const Color(0xFFF3F4F6) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: isHighlighted
            ? Border.all(color: const Color(0xFF182B59), width: 1.5)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isHighlighted
                      ? const Color(0xFF182B59)
                      : const Color(0xFFE5E7EB),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: isHighlighted ? Colors.white : const Color(0xFF182B59),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.getFont(
                    'Manrope',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF374151),
                  ),
                ),
              ),
              if (onEdit != null)
                TextButton.icon(
                  onPressed: onEdit,
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF182B59),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: Text(
                    'Edit',
                    style: GoogleFonts.getFont(
                      'Manrope',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            amountText,
            style: GoogleFonts.getFont(
              'Manrope',
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF182B59),
            ),
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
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
