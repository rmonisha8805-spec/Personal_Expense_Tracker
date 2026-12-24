import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'income_setup_page.dart';
import 'login_page.dart';
import 'main_navigation_page.dart';
import 'services/auth_service.dart';
import 'services/user_profile_service.dart';

/// Automatically routes the user based on Firebase Authentication state and
/// whether they have completed the initial monthly income setup.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final AuthService _authService = AuthService();
  final UserProfileService _profileService = UserProfileService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _authService.authStateChanges,
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingScaffold();
        }

        final user = authSnapshot.data;
        if (user == null) {
          return const LoginPage();
        }

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _profileService.userProfileStream(user.uid),
          builder: (context, profileSnapshot) {
            if (profileSnapshot.connectionState == ConnectionState.waiting) {
              return const _LoadingScaffold();
            }

            if (profileSnapshot.hasError) {
              return _ProfileErrorScaffold(
                title: 'Could Not Load Profile',
                message:
                    'We had trouble loading your MoneyNest profile. Please check your internet connection or try logging in again.',
                onLogout: _authService.logout,
              );
            }

            final doc = profileSnapshot.data;
            if (doc == null || !doc.exists || doc.data() == null) {
              return _ProfileErrorScaffold(
                title: 'Profile Not Found',
                message:
                    'Your account profile could not be found in Firestore. Please log out and try signing up again.',
                onLogout: _authService.logout,
              );
            }

            final profileData = doc.data()!;
            final fullName = (profileData['fullName'] as String?) ??
                user.displayName ??
                'MoneyNest User';
            final monthlyIncome = UserProfileService.parseValidMonthlyIncome(
              profileData['monthlyIncome'],
            );

            if (monthlyIncome == null) {
              return IncomeSetupPage(
                uid: user.uid,
                fullName: fullName,
              );
            }

            return MainNavigationPage(
              uid: user.uid,
              profileData: profileData,
              monthlyIncome: monthlyIncome,
            );
          },
        );
      },
    );
  }
}

class _LoadingScaffold extends StatelessWidget {
  const _LoadingScaffold();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFFE5E7EB),
      body: Center(
        child: CircularProgressIndicator(
          color: Color(0xFF182B59),
        ),
      ),
    );
  }
}

class _ProfileErrorScaffold extends StatelessWidget {
  const _ProfileErrorScaffold({
    required this.title,
    required this.message,
    required this.onLogout,
  });

  final String title;
  final String message;
  final Future<void> Function() onLogout;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE5E7EB),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(25),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 40,
                  color: Color(0xFF182B59),
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.getFont(
                    'Manrope',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF182B59),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.getFont(
                    'Manrope',
                    fontSize: 13,
                    color: const Color(0xFF374151),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: onLogout,
                    icon: const Icon(Icons.logout, size: 18),
                    label: Text(
                      'LOGOUT',
                      style: GoogleFonts.getFont(
                        'Manrope',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF182B59),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
