import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'already_have_an_acount_check.dart';
import 'rounded_input_text_field.dart';
import 'rounded_password_field.dart';
import 'package:frondend/components/background.dart';
import 'package:frondend/components/rounded_button.dart';
import 'package:frondend/screens/signup/signup_screen.dart';
import 'package:frondend/screens/home/home_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:frondend/services/api_service.dart';

class Body extends StatefulWidget {
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final void Function(String message, {bool isError}) showSnackBar;

  const Body({
    super.key,
    required this.emailController,
    required this.passwordController,
    required this.showSnackBar,
  });

  @override
  State<Body> createState() => _BodyState();
}

class _BodyState extends State<Body> {
  Future<void> _login() async {
    final email = widget.emailController.text.trim();
    final password = widget.passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      widget.showSnackBar("Please enter both email and password", isError: true);
      return;
    }

    try {
      final userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email, password: password);

      final user = userCredential.user;

      if (user != null) {
        // 👇 同步到 PostgreSQL
        try {
          await ApiService.syncUser(user.uid, user.email ?? '', user.displayName);
        } catch (e) {
          debugPrint('Login sync to PostgreSQL failed: $e');
        }
      }

      widget.showSnackBar("Welcome back, ${user?.email}");

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
      );
    } on FirebaseAuthException catch (e) {
      widget.showSnackBar("Login failed: ${e.message}", isError: true);
    } catch (e) {
      widget.showSnackBar("Unexpected error: $e", isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    Size size = MediaQuery.of(context).size;
    return Background(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              "Login",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 30),
            ),
            SizedBox(height: size.height * 0.05),
            SvgPicture.asset(
              "assets/icons/login.svg",
              height: size.height * 0.35,
            ),
            SizedBox(height: size.height * 0.03),
            RoundedInputTextField(
              hintText: "Your email",
              icon: Icons.person,
              controller: widget.emailController,
              onChanged: (_) {},
            ),
            RoundedPasswordField(
              controller: widget.passwordController,
              onChanged: (_) {},
            ),
            RoundedButton(
              text: "LOGIN",
              press: _login,
            ),
            SizedBox(height: size.height * 0.03),
            AlreadyHaveAnAcountCheck(
              press: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SignUpScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
