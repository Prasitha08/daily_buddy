import 'package:flutter/material.dart';
import 'signup_screen.dart';
import 'package:daily_buddy/screens/login_form_screen.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFAEE3F8),
      body: SafeArea(
        child: Stack(
          children: [

            // ☁️ Top decorative clouds
            Positioned(
              top: -20,
              left: -25,
              child: _cloudDecoration(),
            ),

            // 😊 Bottom decoration
            Positioned(
              bottom: -35,
              right: -35,
              child: _bottomDecoration(),
            ),

            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 25,
                ),
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(
                    maxWidth: 320,
                  ),
                  padding: const EdgeInsets.fromLTRB(
                    28,
                    48,
                    28,
                    40,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [

                      const Text(
                        'Wellcome',
                        style: TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w700,
                          color: Colors.black,
                        ),
                      ),

                      const SizedBox(height: 8),

                      const Text(
                        'Here you log in securely',
                        style: TextStyle(
                          fontSize: 14,
                          color: Color(0xFF929292),
                        ),
                      ),

                      const SizedBox(height: 35),

                      // 🧍‍♀️ Illustration placeholder
                      Container(
                        height: 190,
                        width: double.infinity,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.menu_book_rounded,
                          size: 105,
                          color: Color(0xFFAEE3F8),
                        ),
                      ),

                      const SizedBox(height: 25),

                      // Login button
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const LoginFormScreen(),
                              ),
                            );

                          },
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                              color: Colors.black,
                              width: 1,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                          child: const Text(
                            'Log in',
                            style: TextStyle(
                              color: Colors.black,
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 15),

                      // Sign Up button
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const SignupScreen(),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            elevation: 0,
                            backgroundColor:
                            const Color(0xFFAEE3F8),
                            foregroundColor: Colors.black,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                              side: const BorderSide(
                                color: Colors.black,
                                width: 1,
                              ),
                            ),
                          ),
                          child: const Text(
                            'Sign Up',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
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

  static Widget _cloudDecoration() {
    return SizedBox(
      width: 190,
      height: 130,
      child: Stack(
        children: [
          Positioned(
            left: 20,
            top: 30,
            child: _circle(70),
          ),
          Positioned(
            left: 65,
            top: 10,
            child: _circle(85),
          ),
          Positioned(
            left: 115,
            top: 35,
            child: _circle(65),
          ),
        ],
      ),
    );
  }

  static Widget _circle(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.35),
        shape: BoxShape.circle,
      ),
    );
  }

  static Widget _bottomDecoration() {
    return SizedBox(
      width: 180,
      height: 130,
      child: CustomPaint(
        painter: SmilePainter(),
      ),
    );
  }
}

class SmilePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.75)
      ..strokeWidth = 13
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final smilePath = Path();

    smilePath.moveTo(25, 65);
    smilePath.quadraticBezierTo(
      size.width / 2,
      125,
      size.width - 20,
      60,
    );

    canvas.drawPath(smilePath, paint);

    paint.style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(60, 30),
      12,
      paint,
    );

    canvas.drawCircle(
      Offset(125, 28),
      12,
      paint,
    );
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}