import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/goal.dart';
import 'user_profile_service.dart';

/// Maximum allowed savings goal target/current amount (₹1,000,000,000).
const double kMaxGoalAmount = 1000000000;

/// Handles Firestore CRUD for `users/{uid}/goals` and provides pure Dart
/// validation helpers for savings goals.
class GoalService {
  GoalService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _goalsCollection(String uid) {
    return _firestore.collection('users').doc(uid).collection('goals');
  }

  /// Streams all saved savings goals for [uid], sorted newest creation first.
  Stream<List<Goal>> goalsStream(String uid) {
    return _goalsCollection(uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map(Goal.fromFirestore).toList(),
        );
  }

  /// Adds a new savings goal document under `users/{uid}/goals`.
  Future<void> addGoal({
    required String uid,
    required String title,
    required double targetAmount,
    required double currentAmount,
  }) {
    return _goalsCollection(uid).add({
      'title': title.trim(),
      'targetAmount': targetAmount,
      'currentAmount': currentAmount,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Updates an existing savings goal document while preserving its `createdAt`.
  Future<void> updateGoal({
    required String uid,
    required String goalId,
    required String title,
    required double targetAmount,
    required double currentAmount,
  }) {
    return _goalsCollection(uid).doc(goalId).update({
      'title': title.trim(),
      'targetAmount': targetAmount,
      'currentAmount': currentAmount,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Deletes a savings goal document belonging to [uid].
  Future<void> deleteGoal({
    required String uid,
    required String goalId,
  }) {
    return _goalsCollection(uid).doc(goalId).delete();
  }

  // ---------------------------------------------------------------------------
  // Validation Helpers
  // ---------------------------------------------------------------------------

  static String? validateTitle(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Please enter a goal title';
    }
    if (text.length > 60) {
      return 'Goal title cannot exceed 60 characters';
    }
    return null;
  }

  static String? validateTargetAmount(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Please enter a target amount';
    }
    final parsed = UserProfileService.parseIncomeInput(text);
    if (parsed == null) {
      return 'Enter a valid amount (up to 2 decimal places)';
    }
    if (parsed <= 0) {
      return 'Target amount must be greater than ₹0';
    }
    if (parsed > kMaxGoalAmount) {
      return 'Amount cannot exceed ${UserProfileService.formatInr(kMaxGoalAmount)}';
    }
    return null;
  }

  static String? validateCurrentAmount(String? value, String? targetText) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Please enter the saved amount (enter 0 if none)';
    }
    final parsed = UserProfileService.parseIncomeInput(text);
    if (parsed == null) {
      return 'Enter a valid amount (up to 2 decimal places)';
    }
    if (parsed < 0) {
      return 'Saved amount cannot be negative';
    }
    if (parsed > kMaxGoalAmount) {
      return 'Amount cannot exceed ${UserProfileService.formatInr(kMaxGoalAmount)}';
    }

    final targetParsed = UserProfileService.parseIncomeInput(targetText ?? '');
    if (targetParsed != null && parsed > targetParsed) {
      return 'Saved amount cannot exceed target amount';
    }

    return null;
  }
}
