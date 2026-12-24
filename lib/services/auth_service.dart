import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Allowed optional gender values.
/// Keep this list in sync with firestore.rules.
const List<String> kGenderOptions = [
  'Male',
  'Female',
  'Non-binary',
  'Prefer not to say',
];

/// Simple exception for user-friendly errors thrown by [AuthService].
class AuthFlowException implements Exception {
  final String message;

  const AuthFlowException(this.message);

  @override
  String toString() => message;
}

/// Handles MoneyNest authentication and user profile storage in Firestore.
///
/// Passwords are ONLY sent to Firebase Authentication and are NEVER saved
/// in Cloud Firestore.
class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  /// Emits the currently signed-in [User], or null when signed out.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Returns the currently signed-in [User], or null if nobody is signed in.
  User? get currentUser => _auth.currentUser;

  /// Registers a new user with email/password, saves their profile in
  /// `users/{uid}`, and atomically reserves their lowercase username in
  /// `usernames/{usernameLower}`.
  ///
  /// If saving the profile or reserving the username fails (for example,
  /// the username is already taken), the newly created Auth account is
  /// deleted so no orphaned account is left behind.
  Future<UserCredential> registerWithEmailAndProfile({
    required String fullName,
    required String username,
    required String email,
    required String password,
    int? age,
    String? gender,
    required String profession,
  }) async {
    final cleanFullName = fullName.trim();
    final cleanUsername = username.trim();
    final usernameLower = cleanUsername.toLowerCase();
    final cleanEmail = email.trim().toLowerCase();
    final cleanProfession = profession.trim();
    final cleanGender = (gender != null && gender.trim().isNotEmpty)
        ? gender.trim()
        : null;

    // Step 1: Create the Firebase Authentication account.
    final credential = await _auth.createUserWithEmailAndPassword(
      email: cleanEmail,
      password: password,
    );

    final user = credential.user;
    if (user == null) {
      throw const AuthFlowException(
        'Account creation failed. Please try again.',
      );
    }

    // Refresh the token so Firestore evaluates the new session with its
    // current email claim when validating the profile write.
    try {
      await user.getIdToken(true);
    } on FirebaseException catch (e, stackTrace) {
      debugPrint(
        'AuthService registration token refresh failed: '
        'code=${e.code}, message=${e.message}',
      );
      debugPrintStack(stackTrace: stackTrace);
      await _safeDeleteUser(user);
      throw const AuthFlowException(
        'Could not finish setting up your account. Please try again.',
      );
    }

    // Step 2: Atomically write both the user profile and the unique username
    // lock document. Firestore Security Rules verify both documents together.
    final userRef = _firestore.collection('users').doc(user.uid);
    final usernameRef = _firestore.collection('usernames').doc(usernameLower);

    final profileData = <String, dynamic>{
      'uid': user.uid,
      'fullName': cleanFullName,
      'username': cleanUsername,
      'usernameLower': usernameLower,
      'email': cleanEmail,
      'age': ?age,
      'gender': ?cleanGender,
      'profession': cleanProfession,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    final usernameLockData = <String, dynamic>{
      'uid': user.uid,
      'createdAt': FieldValue.serverTimestamp(),
    };

    try {
      final batch = _firestore.batch();
      batch.set(userRef, profileData);
      batch.set(usernameRef, usernameLockData);
      await batch.commit();
    } on FirebaseException catch (e, stackTrace) {
      debugPrint(
        'AuthService registration profile/reservation batch failed: '
        'code=${e.code}, message=${e.message}, uid=${user.uid}, '
        'usernameLower=$usernameLower',
      );
      debugPrintStack(stackTrace: stackTrace);

      // Roll back the Auth account so the user can retry with another username.
      await _safeDeleteUser(user);

      if (e.code == 'already-exists') {
        throw const AuthFlowException(
          'That username is already in use. Please choose another username.',
        );
      }
      if (e.code == 'permission-denied') {
        throw const AuthFlowException(
          'Firebase could not authorize the profile and username save. '
          'Please try again, or choose another username.',
        );
      }
      if (e.code == 'unauthenticated') {
        throw const AuthFlowException(
          'Your registration session expired. Please try again.',
        );
      }
      if (e.code == 'unavailable' ||
          e.code == 'network-request-failed' ||
          e.code == 'deadline-exceeded') {
        throw const AuthFlowException(
          'Network error while saving your profile. Please check your connection and try again.',
        );
      }
      throw const AuthFlowException(
        'Could not save your profile. Please try again.',
      );
    } catch (e, stackTrace) {
      debugPrint('AuthService unexpected registration write failure: $e');
      debugPrintStack(stackTrace: stackTrace);
      await _safeDeleteUser(user);
      throw const AuthFlowException(
        'Something went wrong while creating your account. Please try again.',
      );
    }

    // Step 3: Set the Auth display name as a convenience (non-fatal if it fails).
    try {
      await user.updateDisplayName(cleanFullName);
    } catch (_) {
      // Profile is already safely stored in Firestore.
    }

    return credential;
  }

  /// Signs an existing user in using their email address and password.
  Future<UserCredential> loginWithEmail({
    required String email,
    required String password,
  }) {
    return _auth.signInWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
  }

  /// Streams the signed-in user's private profile document from `users/{uid}`.
  Stream<DocumentSnapshot<Map<String, dynamic>>> userProfileStream(String uid) {
    return _firestore.collection('users').doc(uid).snapshots();
  }

  /// Signs out the current user.
  Future<void> logout() {
    return _auth.signOut();
  }

  Future<void> _safeDeleteUser(User user) async {
    try {
      await user.delete();
    } on FirebaseException catch (e, stackTrace) {
      debugPrint(
        'AuthService registration rollback failed: '
        'code=${e.code}, message=${e.message}, uid=${user.uid}',
      );
      debugPrintStack(stackTrace: stackTrace);
      // Fallback: make sure the user is at least signed out locally.
      try {
        await _auth.signOut();
      } on FirebaseException catch (signOutError, signOutStackTrace) {
        debugPrint(
          'AuthService sign-out fallback failed: '
          'code=${signOutError.code}, message=${signOutError.message}',
        );
        debugPrintStack(stackTrace: signOutStackTrace);
      }
    }
  }
}
