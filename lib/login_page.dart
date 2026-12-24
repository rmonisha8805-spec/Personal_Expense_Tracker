import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'register_page.dart';
import 'services/auth_service.dart';
import 'widgets/app_feedback.dart';
import 'widgets/focus_aware_text_form_field.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final formKey = GlobalKey<FormState>();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  AuthService? _authService;
  AuthService get _service => _authService ??= AuthService();

  bool hidePassword = true;
  bool isLoading = false;

  Future<void> loginUser() async {
    if (!formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      await _service.loginWithEmail(
        email: emailController.text,
        password: passwordController.text,
      );
      // AuthGate automatically switches to HomePage when sign-in succeeds.
    } on FirebaseAuthException catch (e) {
      String message = 'Login failed. Please check your email and password.';

      if (e.code == 'invalid-credential' ||
          e.code == 'user-not-found' ||
          e.code == 'wrong-password') {
        message = 'Invalid email or password.';
      } else if (e.code == 'invalid-email') {
        message = 'Please enter a valid email address.';
      } else if (e.code == 'user-disabled') {
        message = 'This account has been disabled.';
      } else if (e.code == 'network-request-failed') {
        message = 'Please check your internet connection.';
      } else if (e.code == 'too-many-requests') {
        message = 'Too many attempts. Please try again later.';
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppFeedback.snackBar(message, type: AppFeedbackType.error),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppFeedback.snackBar(
          'Something went wrong. Please try again.',
          type: AppFeedbackType.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE5E7EB),

      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(25),

          child: Form(
            key: formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [

                const SizedBox(height: 30),

                // Welcome Text
                Text(
                  'Welcome Back!',
                  style: GoogleFonts.getFont(
                    'Manrope',
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF182B59),
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  'Login to your MoneyNest account',
                  style: GoogleFonts.getFont(
                    'Manrope',
                    fontSize: 14,
                    color: const Color(0xFF374151),
                  ),
                ),

                const SizedBox(height: 35),

                // Email Address
                FocusAwareTextFormField(
                  label: 'Email Address',
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    hintStyle: GoogleFonts.getFont('Manrope'),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your email address';
                    }
                    if (!RegExp(
                      r'^[\w.-]+@([\w-]+\.)+[\w-]{2,}$',
                    ).hasMatch(value.trim())) {
                      return 'Enter a valid email address';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 20),

                // Password
                FocusAwareTextFormField(
                  label: 'Password',
                  controller: passwordController,
                  obscureText: hidePassword,
                  decoration: InputDecoration(
                    hintStyle: GoogleFonts.getFont('Manrope'),
                    filled: true,
                    fillColor: Colors.white,
                    suffixIcon: IconButton(
                      icon: Icon(
                        hidePassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () {
                        setState(() {
                          hidePassword = !hidePassword;
                        });
                      },
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your password';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 30),

                // Login Button
                SizedBox(
                  width: double.infinity,
                  height: 50,

                  child: ElevatedButton(
                    onPressed: isLoading ? null : loginUser,

                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF182B59),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),

                    child: isLoading
                        ? const CircularProgressIndicator(
                            color: Colors.white,
                          )
                        : Text(
                            'LOGIN',
                            style: GoogleFonts.getFont(
                              'Manrope',
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 20),

                // Registration Navigation
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const RegisterPage(),
                      ),
                    );
                  },

                  child: Text(
                    "Don't have an account? Sign Up",
                    style: GoogleFonts.getFont(
                      'Manrope',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF182B59),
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
