import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../models/expense.dart';
import '../services/expense_service.dart';
import '../services/user_profile_service.dart';

/// Reusable MoneyNest list card displaying a single saved expense with
/// optional Edit and Delete actions.
class ExpenseTile extends StatelessWidget {
  const ExpenseTile({
    super.key,
    required this.expense,
    this.onEdit,
    this.onDelete,
  });

  final Expense expense;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final categoryColor = Expense.colorForCategory(expense.category);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: categoryColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Expense.iconForCategory(expense.category),
              color: categoryColor,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expense.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.getFont(
                    'Manrope',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF182B59),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${expense.category} • ${ExpenseService.formatDate(expense.date)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.getFont(
                    'Manrope',
                    fontSize: 12,
                    color: const Color(0xFF374151),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                UserProfileService.formatInr(expense.amount),
                style: GoogleFonts.getFont(
                  'Manrope',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF182B59),
                ),
              ),
              if (onEdit != null || onDelete != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (onEdit != null)
                      IconButton(
                        tooltip: 'Edit expense',
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        color: const Color(0xFF182B59),
                        padding: const EdgeInsets.all(4),
                        constraints: const BoxConstraints(),
                        visualDensity: VisualDensity.compact,
                      ),
                    if (onDelete != null)
                      IconButton(
                        tooltip: 'Delete expense',
                        onPressed: onDelete,
                        icon: const Icon(Icons.delete_outline, size: 18),
                        color: Colors.red.shade700,
                        padding: const EdgeInsets.all(4),
                        constraints: const BoxConstraints(),
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
