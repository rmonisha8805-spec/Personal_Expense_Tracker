import 'package:cloud_firestore/cloud_firestore.dart';

/// Maximum allowed monthly income (₹1,000,000,000).
/// Keep in sync with firestore.rules.
const double kMaxMonthlyIncome = 1000000000;

/// Handles reading and updating MoneyNest user profile fields in Firestore
/// (such as monthly income and profile details) and provides shared INR formatting/validation.
class UserProfileService {
  UserProfileService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  /// Streams the signed-in user's profile document from `users/{uid}`.
  Stream<DocumentSnapshot<Map<String, dynamic>>> userProfileStream(String uid) {
    return _firestore.collection('users').doc(uid).snapshots();
  }

  /// Updates only `monthlyIncome` and `updatedAt` on `users/{uid}`.
  Future<void> updateMonthlyIncome({
    required String uid,
    required double income,
  }) {
    return _firestore.collection('users').doc(uid).update({
      'monthlyIncome': income,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Updates profile details (`fullName`, `age`, `gender`, `profession`, `monthlyIncome`)
  /// while keeping identity fields (`uid`, `username`, `usernameLower`, `email`, `createdAt`) untouched.
  Future<void> updateProfile({
    required String uid,
    required String fullName,
    required int age,
    String? gender,
    required String profession,
    required double monthlyIncome,
  }) {
    final cleanFullName = fullName.trim();
    final cleanProfession = profession.trim();
    final cleanGender = (gender != null && gender.trim().isNotEmpty)
        ? gender.trim()
        : null;

    final updateData = <String, dynamic>{
      'fullName': cleanFullName,
      'age': age,
      'gender': cleanGender,
      'profession': cleanProfession,
      'monthlyIncome': monthlyIncome,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    return _firestore.collection('users').doc(uid).update(updateData);
  }

  /// Returns a valid monthly income if [raw] is a finite number in
  /// `(0, kMaxMonthlyIncome]`, or `null` if missing/invalid.
  static double? parseValidMonthlyIncome(dynamic raw) {
    if (raw is num && raw.isFinite && raw > 0 && raw <= kMaxMonthlyIncome) {
      return raw.toDouble();
    }
    return null;
  }

  /// Parses a user-entered income string (allowing optional commas).
  /// Returns `null` if the text cannot be parsed as a valid number.
  static double? parseIncomeInput(String input) {
    final cleaned = input.trim().replaceAll(',', '');
    if (cleaned.isEmpty) return null;
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(cleaned)) {
      return null;
    }
    final parsed = double.tryParse(cleaned);
    if (parsed == null || !parsed.isFinite) return null;
    return parsed;
  }

  /// Shared form validator for monthly income inputs.
  static String? validateMonthlyIncomeInput(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Please enter your monthly income';
    }

    final parsed = parseIncomeInput(text);
    if (parsed == null) {
      return 'Enter a valid amount (up to 2 decimal places)';
    }

    if (parsed <= 0) {
      return 'Monthly income must be greater than ₹0';
    }

    if (parsed > kMaxMonthlyIncome) {
      return 'Amount cannot exceed ${formatInr(kMaxMonthlyIncome)}';
    }

    return null;
  }

  static String? validateFullName(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Please enter your full name';
    }
    if (text.length < 2 || text.length > 60) {
      return 'Full name must be between 2 and 60 characters';
    }
    return null;
  }

  static String? validateAge(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Please enter your age';
    }
    final age = int.tryParse(text);
    if (age == null || age < 13 || age > 120) {
      return 'Please enter a valid age between 13 and 120';
    }
    return null;
  }

  static String? validateProfession(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Please enter your profession';
    }
    if (text.length < 2 || text.length > 60) {
      return 'Profession must be between 2 and 60 characters';
    }
    return null;
  }

  /// Formats a numeric amount in INR using Indian digit grouping,
  /// e.g. `45000` -> `₹45,000.00`, `125000.5` -> `₹1,25,000.50`.
  static String formatInr(double amount) {
    final isNegative = amount < 0;
    final fixed = amount.abs().toStringAsFixed(2);
    final parts = fixed.split('.');
    final integerPart = parts[0];
    final decimalPart = parts[1];

    String grouped;
    if (integerPart.length <= 3) {
      grouped = integerPart;
    } else {
      final lastThree = integerPart.substring(integerPart.length - 3);
      var rest = integerPart.substring(0, integerPart.length - 3);
      final groups = <String>[];
      while (rest.length > 2) {
        groups.insert(0, rest.substring(rest.length - 2));
        rest = rest.substring(0, rest.length - 2);
      }
      if (rest.isNotEmpty) {
        groups.insert(0, rest);
      }
      grouped = '${groups.join(',')},$lastThree';
    }

    final prefix = isNegative ? '-₹' : '₹';
    return '$prefix$grouped.$decimalPart';
  }
}
