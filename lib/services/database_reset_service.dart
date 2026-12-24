import 'package:cloud_firestore/cloud_firestore.dart';

/// Handles Option 1 Database Reset for the authenticated user:
/// deletes all expense documents under `users/{uid}/expenses`, all savings goals
/// under `users/{uid}/goals`, and removes `monthlyIncome` from `users/{uid}`.
///
/// Preserves:
/// - Firebase Authentication account and UID
/// - Personal profile fields (fullName, username, usernameLower, email, age,
///   gender, profession, createdAt)
/// - Username uniqueness reservation (`usernames/{usernameLower}`)
class DatabaseResetService {
  DatabaseResetService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  /// Stay safely below Firestore's 500-operation WriteBatch limit.
  static const int _maxDeletesPerBatch = 450;

  Future<void> resetUserFinancialData(String uid) async {
    final userRef = _firestore.collection('users').doc(uid);

    // 1. Delete all expenses in `users/{uid}/expenses`
    final expensesSnapshot = await userRef.collection('expenses').get();
    final expenseDocs = expensesSnapshot.docs;

    for (var i = 0; i < expenseDocs.length; i += _maxDeletesPerBatch) {
      final end = (i + _maxDeletesPerBatch < expenseDocs.length)
          ? i + _maxDeletesPerBatch
          : expenseDocs.length;
      final batch = _firestore.batch();
      for (var j = i; j < end; j++) {
        batch.delete(expenseDocs[j].reference);
      }
      await batch.commit();
    }

    // 2. Delete all savings goals in `users/{uid}/goals`
    final goalsSnapshot = await userRef.collection('goals').get();
    final goalDocs = goalsSnapshot.docs;

    for (var i = 0; i < goalDocs.length; i += _maxDeletesPerBatch) {
      final end = (i + _maxDeletesPerBatch < goalDocs.length)
          ? i + _maxDeletesPerBatch
          : goalDocs.length;
      final batch = _firestore.batch();
      for (var j = i; j < end; j++) {
        batch.delete(goalDocs[j].reference);
      }
      await batch.commit();
    }

    // 3. Remove monthlyIncome so AuthGate automatically routes back to
    // IncomeSetupPage while keeping the user signed in.
    await userRef.update({
      'monthlyIncome': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
