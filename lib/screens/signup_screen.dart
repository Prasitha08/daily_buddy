
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  bool showPassword = false;
  bool showConfirmPassword = false;
  bool isLoading = false;

  // 🔥 Firebase Signup + Profile Save
  Future<void> createAccount() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text.trim();
    final confirmPassword = confirmPasswordController.text.trim();

    // Empty fields
    if (name.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty) {
      await _showPopup(
        'Oops! 😅',
        'Please fill in all the fields.',
      );
      return;
    }

    // Password mismatch
    if (password != confirmPassword) {
      await _showPopup(
        'Password Error 🔐',
        'Passwords do not match.',
      );
      return;
    }

    // Password length
    if (password.length < 6) {
      await _showPopup(
        'Weak Password 🔐',
        'Password must contain at least 6 characters.',
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      // 🔥 Create Firebase account
      final userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;

      if (user != null) {
        // Save display name in Firebase Authentication
        await user.updateDisplayName(name);

        // 🔥 Save user profile in Firestore
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('profile')
            .doc('info')
            .set({
          'name': name,
          'email': email,
          'photoUrl': null,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      if (!mounted) return;

      await _showPopup(
        'Account Created! 🎉',
        'Your account has been created successfully.',
      );

      if (!mounted) return;

      // Go back to Login screen
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      String message;

      switch (e.code) {
        case 'email-already-in-use':
          message =
          'This email is already registered. Please log in.';
          break;

        case 'invalid-email':
          message = 'Please enter a valid email address.';
          break;

        case 'weak-password':
          message =
          'Password is too weak. Please use a stronger password.';
          break;

        case 'operation-not-allowed':
          message =
          'Email/password authentication is not enabled in Firebase.';
          break;

        default:
          message =
          'Could not create your account. Please try again.';
      }

      if (mounted) {
        await _showPopup(
          'Signup Failed ❌',
          message,
        );
      }
    } catch (e) {
      if (mounted) {
        await _showPopup(
          'Something went wrong ⚠️',
          'Could not save your profile. Please try again.',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // 🔔 Popup
  Future<void> _showPopup(
      String title,
      String message,
      ) async {
    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text(
                'OK',
                style: TextStyle(
                  color: Colors.black,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFAEE3F8),
      body: SafeArea(
        child: Stack(
          children: [
            // 🌿 Top decoration
            Positioned(
              top: 0,
              right: 20,
              child: _topDecoration(),
            ),

            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 20,
                ),
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(
                    maxWidth: 320,
                  ),
                  padding: const EdgeInsets.fromLTRB(
                    32,
                    45,
                    32,
                    40,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Title
                      const Text(
                        'Sign up',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: Colors.black,
                        ),
                      ),

                      const SizedBox(height: 10),

                      // Subtitle
                      const Text(
                        "Create an account, It's free",
                        style: TextStyle(
                          fontSize: 14,
                          color: Color(0xFF929292),
                        ),
                      ),

                      const SizedBox(height: 45),

                      // 👤 Name
                      _buildTextField(
                        controller: nameController,
                        label: 'Name',
                        obscureText: false,
                      ),

                      const SizedBox(height: 28),

                      // 📧 Email
                      _buildTextField(
                        controller: emailController,
                        label: 'Email',
                        obscureText: false,
                      ),

                      const SizedBox(height: 28),

                      // 🔐 Password
                      _buildTextField(
                        controller: passwordController,
                        label: 'Password',
                        obscureText: !showPassword,
                        isPassword: true,
                        showPassword: showPassword,
                        onEyePressed: () {
                          setState(() {
                            showPassword = !showPassword;
                          });
                        },
                      ),

                      const SizedBox(height: 28),

                      // 🔐 Confirm Password
                      _buildTextField(
                        controller: confirmPasswordController,
                        label: 'Confirm Password',
                        obscureText: !showConfirmPassword,
                        isPassword: true,
                        showPassword: showConfirmPassword,
                        onEyePressed: () {
                          setState(() {
                            showConfirmPassword =
                            !showConfirmPassword;
                          });
                        },
                      ),

                      const SizedBox(height: 45),

                      // 🚀 Sign Up Button
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          onPressed: isLoading ? null : createAccount,
                          style: ElevatedButton.styleFrom(
                            elevation: 0,
                            backgroundColor:
                            const Color(0xFFE1E1E1),
                            disabledBackgroundColor:
                            const Color(0xFFE1E1E1),
                            foregroundColor: Colors.black,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                              side: const BorderSide(
                                color: Colors.black,
                                width: 1,
                              ),
                            ),
                          ),
                          child: isLoading
                              ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black,
                            ),
                          )
                              : const Text(
                            'Sign Up',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 35),

                      // Login navigation
                      RichText(
                        text: TextSpan(
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF929292),
                          ),
                          children: [
                            const TextSpan(
                              text: 'Already have an account? ',
                            ),
                            WidgetSpan(
                              child: GestureDetector(
                                onTap: isLoading
                                    ? null
                                    : () {
                                  Navigator.pop(context);
                                },
                                child: const Text(
                                  'Log In',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.black,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ✏️ Text field
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required bool obscureText,
    bool isPassword = false,
    bool showPassword = false,
    VoidCallback? onEyePressed,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: label == 'Email'
          ? TextInputType.emailAddress
          : TextInputType.text,
      style: const TextStyle(
        fontSize: 14,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(
          fontSize: 12,
          color: Color(0xFF9B9B9B),
        ),
        floatingLabelBehavior: FloatingLabelBehavior.never,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 0,
          vertical: 8,
        ),
        border: const UnderlineInputBorder(
          borderSide: BorderSide(
            color: Color(0xFFBDBDBD),
          ),
        ),
        enabledBorder: const UnderlineInputBorder(
          borderSide: BorderSide(
            color: Color(0xFFBDBDBD),
          ),
        ),
        focusedBorder: const UnderlineInputBorder(
          borderSide: BorderSide(
            color: Colors.black,
          ),
        ),
        // 👁️ Password ON / OFF
        suffixIcon: isPassword
            ? IconButton(
          onPressed: onEyePressed,
          icon: Icon(
            showPassword
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            size: 19,
            color: const Color(0xFF777777),
          ),
        )
            : null,
      ),
    );
  }

  // 🌿 Simple top decoration
  Widget _topDecoration() {
    return SizedBox(
      width: 150,
      height: 100,
      child: CustomPaint(
        painter: LeafPainter(),
      ),
    );
  }
}

// 🌿 Leaf decoration painter
class LeafPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.fill;

    final stem = Paint()
      ..color = Colors.black
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final path = Path();

    path.moveTo(20, 70);

    path.quadraticBezierTo(
      70,
      45,
      130,
      5,
    );

    canvas.drawPath(path, stem);

    // Leaves
    for (int i = 0; i < 6; i++) {
      final x = 35.0 + (i * 17);
      final y = 60.0 - (i * 9);

      final leaf = Path();

      leaf.moveTo(x, y);

      leaf.quadraticBezierTo(
        x - 18,
        y - 8,
        x - 20,
        y - 18,
      );

      leaf.quadraticBezierTo(
        x - 4,
        y - 15,
        x,
        y,
      );

      canvas.drawPath(leaf, paint);
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) {
    return false;
  }
}