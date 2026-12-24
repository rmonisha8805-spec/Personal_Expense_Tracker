import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a savings goal stored in `users/{uid}/goals/{goalId}`.
class Goal {
  const Goal({
    required this.id,
    required this.title,
    required this.targetAmount,
    required this.currentAmount,
    required this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final double targetAmount;
  final double currentAmount;
  final DateTime createdAt;
  final DateTime? updatedAt;

  /// Creates a [Goal] from a Firestore document snapshot.
  factory Goal.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final rawTarget = data['targetAmount'];
    final rawCurrent = data['currentAmount'];
    final rawCreatedAt = data['createdAt'];
    final rawUpdatedAt = data['updatedAt'];

    return Goal(
      id: doc.id,
      title: (data['title'] as String?) ?? 'Untitled Goal',
      targetAmount: rawTarget is num ? rawTarget.toDouble() : 0.0,
      currentAmount: rawCurrent is num ? rawCurrent.toDouble() : 0.0,
      createdAt:
          rawCreatedAt is Timestamp ? rawCreatedAt.toDate() : DateTime.now(),
      updatedAt: rawUpdatedAt is Timestamp ? rawUpdatedAt.toDate() : null,
    );
  }

  /// Calculates the progress ratio (0.0 to 1.0), capped at 1.0 (100%).
  double get progressRatio {
    if (targetAmount <= 0) return 0.0;
    final ratio = currentAmount / targetAmount;
    return ratio > 1.0 ? 1.0 : ratio;
  }

  /// Calculates the percentage progress (0 to 100), capped at 100%.
  double get percentageProgress => progressRatio * 100;

  /// Calculates the remaining amount needed to reach target (never negative).
  double get remainingAmount {
    final remaining = targetAmount - currentAmount;
    return remaining < 0 ? 0.0 : remaining;
  }

  /// Whether the goal is completed (`currentAmount >= targetAmount`).
  bool get isCompleted => currentAmount >= targetAmount;
}
