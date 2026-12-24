import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

/// Allowed MoneyNest expense categories.
/// Keep this list in sync with `isValidExpenseCategory` in firestore.rules.
const List<String> kExpenseCategories = [
  'Food',
  'Groceries',
  'Water',
  'Electricity',
  'Rent',
  'Transport',
  'Education',
  'Healthcare',
  'Shopping',
  'Entertainment',
  'Others',
];

/// Represents a single saved expense in `users/{uid}/expenses/{expenseId}`.
class Expense {
  const Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.date,
    required this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final double amount;
  final String category;
  final DateTime date;
  final DateTime createdAt;
  final DateTime? updatedAt;

  /// Creates an [Expense] from a Firestore document snapshot.
  factory Expense.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final rawAmount = data['amount'];
    final rawDate = data['date'];
    final rawCreatedAt = data['createdAt'];
    final rawUpdatedAt = data['updatedAt'];

    return Expense(
      id: doc.id,
      title: (data['title'] as String?) ?? 'Untitled Expense',
      amount: rawAmount is num ? rawAmount.toDouble() : 0,
      category: (data['category'] as String?) ?? 'Others',
      date: rawDate is Timestamp ? rawDate.toDate() : DateTime.now(),
      createdAt:
          rawCreatedAt is Timestamp ? rawCreatedAt.toDate() : DateTime.now(),
      updatedAt: rawUpdatedAt is Timestamp ? rawUpdatedAt.toDate() : null,
    );
  }

  /// Converts category name to an icon harmonious with MoneyNest's UI.
  static IconData iconForCategory(String category) {
    switch (category) {
      case 'Food':
        return Icons.restaurant_outlined;
      case 'Groceries':
        return Icons.local_grocery_store_outlined;
      case 'Water':
        return Icons.water_drop_outlined;
      case 'Electricity':
        return Icons.bolt_outlined;
      case 'Rent':
        return Icons.home_outlined;
      case 'Transport':
        return Icons.directions_bus_outlined;
      case 'Education':
        return Icons.school_outlined;
      case 'Healthcare':
        return Icons.local_hospital_outlined;
      case 'Shopping':
        return Icons.shopping_bag_outlined;
      case 'Entertainment':
        return Icons.movie_outlined;
      case 'Others':
      default:
        return Icons.category_outlined;
    }
  }

  /// Returns a distinct, attractive shade of blue for each category,
  /// avoiding gold/amber/yellow tones to match MoneyNest's design system.
  static Color colorForCategory(String category) {
    switch (category) {
      case 'Food':
        return const Color(0xFF182B59); // Deep Navy
      case 'Groceries':
        return const Color(0xFF1E3A8A); // Blue 900
      case 'Water':
        return const Color(0xFF2563EB); // Blue 600
      case 'Electricity':
        return const Color(0xFF3B82F6); // Blue 500
      case 'Rent':
        return const Color(0xFF1E40AF); // Blue 800
      case 'Transport':
        return const Color(0xFF0284C7); // Sky 600
      case 'Education':
        return const Color(0xFF4F46E5); // Indigo 600
      case 'Healthcare':
        return const Color(0xFF0D9488); // Teal 600
      case 'Shopping':
        return const Color(0xFF6366F1); // Indigo 500
      case 'Entertainment':
        return const Color(0xFF0EA5E9); // Sky 500
      case 'Others':
      default:
        return const Color(0xFF64748B); // Slate 500
    }
  }
}
