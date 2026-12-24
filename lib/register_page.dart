import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'services/auth_service.dart';
import 'widgets/app_feedback.dart';
import 'widgets/focus_aware_text_form_field.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final formKey = GlobalKey<FormState>();

  final fullNameController = TextEditingController();
  final usernameController = TextEditingController();
  final emailController = TextEditingController();
  final professionController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  final AuthService _authService = AuthService();

  bool hidePassword = true;
  bool hideConfirmPassword = true;
  bool isLoading = false;

  // Firebase registration + Firestore profile & unique username reservation
  Future<void> registerUser() async {
    if (!formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      await _authService.registerWithEmailAndProfile(
        fullName: fullNameController.text,
        username: usernameController.text,
        email: emailController.text,
        password: passwordController.text,
        profession: professionController.text,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        AppFeedback.snackBar(
          'Account created successfully!',
          type: AppFeedbackType.success,
        ),
      );

      // Return to AuthGate, which automatically displays HomePage.
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on AuthFlowException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppFeedback.snackBar(e.message, type: AppFeedbackType.error),
      );
    } on FirebaseAuthException catch (e, stackTrace) {
      debugPrint(
        'RegisterPage Firebase Authentication failure: '
        'code=${e.code}, message=${e.message}',
      );
      debugPrintStack(stackTrace: stackTrace);
      String message = 'Registration failed. Please try again.';

      if (e.code == 'email-already-in-use') {
        message = 'This email is already registered.';
      } else if (e.code == 'weak-password') {
        message = 'Please choose a stronger password.';
      } else if (e.code == 'invalid-email') {
        message = 'Please enter a valid email address.';
      } else if (e.code == 'operation-not-allowed') {
        message = 'Email registration is not enabled.';
      } else if (e.code == 'network-request-failed') {
        message = 'Please check your internet connection.';
      } else if (e.code == 'too-many-requests') {
        message = 'Too many attempts. Please try again later.';
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        AppFeedback.snackBar(message, type: AppFeedbackType.error),
      );
    } catch (e, stackTrace) {
      debugPrint('RegisterPage unexpected registration failure: $e');
      debugPrintStack(stackTrace: stackTrace);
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

  InputDecoration _inputDecoration(String label, {Widget? suffixIcon}) {
    return InputDecoration(
      hintText: label,
      hintStyle: GoogleFonts.getFont('Manrope', color: const Color(0xFF4B5563)),
      filled: true,
      fillColor: Colors.white,
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF182B59), width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.red, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.red, width: 1.5),
      ),
    );
  }

  @override
  void dispose() {
    fullNameController.dispose();
    usernameController.dispose();
    emailController.dispose();
    professionController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE5E7EB),

      appBar: AppBar(
        title: Text(
          'Create Account',
          style: GoogleFonts.getFont(
            'Manrope',
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color(0xFF182B59),
        foregroundColor: Colors.white,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(25),

        child: Form(
          key: formKey,

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Full Name field
              FocusAwareTextFormField(
                label: 'Full Name',
                controller: fullNameController,
                textCapitalization: TextCapitalization.words,
                decoration: _inputDecoration('Full Name'),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) {
                    return 'Please enter your full name';
                  }
                  if (text.length < 2) {
                    return 'Full name must have at least 2 characters';
                  }
                  if (text.length > 60) {
                    return 'Full name cannot exceed 60 characters';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 18),

              // Username field
              FocusAwareTextFormField(
                label: 'Username',
                controller: usernameController,
                decoration: _inputDecoration('Username'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a username';
                  }

                  if (value.trim().length < 3) {
                    return 'Username must have at least 3 characters';
                  }

                  if (value.trim().length > 20) {
                    return 'Username cannot exceed 20 characters';
                  }

                  if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(value.trim())) {
                    return 'Only letters, numbers and underscores allowed';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 6),

              // Username conditions (matching existing theme instead of bright red)
              Text(
                'Username must contain: 3–20 characters, letters, numbers and underscores only.',
                style: GoogleFonts.getFont(
                  'Manrope',
                  fontSize: 12,
                  color: const Color(0xFF4B5563),
                ),
              ),

              const SizedBox(height: 18),

              // Email field
              FocusAwareTextFormField(
                label: 'Email Address',
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: _inputDecoration('Email Address'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter your email';
                  }

                  if (!RegExp(r'^[\w.-]+@([\w-]+\.)+[\w-]{2,}$')
                      .hasMatch(value.trim())) {
                    return 'Enter a valid email address';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 18),

              // Profession field
              FocusAwareTextFormField(
                label: 'Profession',
                controller: professionController,
                textCapitalization: TextCapitalization.words,
                decoration: _inputDecoration('Profession'),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) {
                    return 'Please enter your profession';
                  }
                  if (text.length < 2) {
                    return 'Profession must have at least 2 characters';
                  }
                  if (text.length > 60) {
                    return 'Profession cannot exceed 60 characters';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 18),

              // Password field
              FocusAwareTextFormField(
                label: 'Create Password',
                controller: passwordController,
                obscureText: hidePassword,
                decoration: _inputDecoration(
                  'Create Password',
                  suffixIcon: IconButton(
                    icon: Icon(
                      hidePassword ? Icons.visibility_off : Icons.visibility,
                    ),
                    onPressed: () {
                      setState(() {
                        hidePassword = !hidePassword;
                      });
                    },
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please create a password';
                  }

                  if (value.length < 8) {
                    return 'Minimum 8 characters required';
                  }

                  if (!RegExp(r'[A-Z]').hasMatch(value)) {
                    return 'Add an uppercase letter';
                  }

                  if (!RegExp(r'[a-z]').hasMatch(value)) {
                    return 'Add a lowercase letter';
                  }

                  if (!RegExp(r'[0-9]').hasMatch(value)) {
                    return 'Add a number';
                  }

                  if (!RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=\[\]\\\/;~`]')
                      .hasMatch(value)) {
                    return 'Add a special character';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 6),

              // Password conditions (matching theme instead of bright red)
              Text(
                'Password must contain: 8+ characters, uppercase letter, lowercase letter, number, special character.',
                style: GoogleFonts.getFont(
                  'Manrope',
                  fontSize: 12,
                  color: const Color(0xFF4B5563),
                ),
              ),

              const SizedBox(height: 18),

              // Confirm Password field
              FocusAwareTextFormField(
                label: 'Confirm Password',
                controller: confirmPasswordController,
                obscureText: hideConfirmPassword,
                decoration: _inputDecoration(
                  'Confirm Password',
                  suffixIcon: IconButton(
                    icon: Icon(
                      hideConfirmPassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                    onPressed: () {
                      setState(() {
                        hideConfirmPassword = !hideConfirmPassword;
                      });
                    },
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please confirm your password';
                  }

                  if (value != passwordController.text) {
                    return 'Passwords do not match';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 30),

              // Register button
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: isLoading ? null : registerUser,

                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF182B59),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),

                  child: isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          'REGISTER',
                          style: GoogleFonts.getFont(
                            'Manrope',
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 20),

              // Login navigation
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                },

                child: Text(
                  'Already have an account? Login',
                  style: GoogleFonts.getFont(
                    'Manrope',
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF182B59),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
