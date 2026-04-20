import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:frondend/components/rounded_button.dart';
import 'package:frondend/screens/login/components/already_have_an_acount_check.dart';
import 'package:frondend/screens/login/components/rounded_input_text_field.dart';
import 'package:frondend/screens/login/components/rounded_password_field.dart';
import 'package:frondend/screens/login/login_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'background.dart';
import 'or_divider.dart';
import 'social_icon.dart';

import 'package:frondend/services/api_service.dart';

class Body extends StatefulWidget {
  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;
  final void Function(String message, {bool isError}) showSnackBar;

  const Body({
    super.key,
    required this.nameController,
    required this.emailController,
    required this.passwordController,
    required this.confirmPasswordController,
    required this.showSnackBar,
  });

  @override
  State<Body> createState() => _BodyState();
}

class _BodyState extends State<Body> {
  bool _isLoading = false;

  Future<void> _register(BuildContext context) async {
    final name = widget.nameController.text.trim();
    final email = widget.emailController.text.trim();
    final password = widget.passwordController.text;
    final confirmPassword = widget.confirmPasswordController.text;

    final emailRegex = RegExp(r"^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$");

    if (name.isEmpty || email.isEmpty || password.isEmpty || confirmPassword.isEmpty) {
      widget.showSnackBar("Please fill in all fields", isError: true);
      return;
    }

    if (!emailRegex.hasMatch(email)) {
      widget.showSnackBar("Please enter a valid email address", isError: true);
      return;
    }

    if (password != confirmPassword) {
      widget.showSnackBar('Passwords do not match', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final auth = FirebaseAuth.instance;
      final userCredential = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      await userCredential.user?.updateDisplayName(name);

      // Firestore code removed as we migrated to PostgreSQL

      // ⬅️ 同时同步到 PostgreSQL
      try {
        await ApiService.syncUser(userCredential.user!.uid, email, name);
      } catch (e) {
        debugPrint('PostgreSQL sync failed: $e');
        // Note: We don't fail the whole registration if SQL sync fails, 
        // but in production we might want a retry mechanism.
      }

      widget.showSnackBar('Signup Successful');

      widget.nameController.clear();
      widget.emailController.clear();
      widget.passwordController.clear();
      widget.confirmPasswordController.clear();

      await Future.delayed(const Duration(seconds: 1));
      if (!context.mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'email-already-in-use':
          message = 'This email is already in use.';
          break;
        case 'invalid-email':
          message = 'Invalid email format.';
          break;
        case 'weak-password':
          message = 'Password should be at least 6 characters.';
          break;
        default:
          message = 'Signup failed. ${e.message}';
      }
      widget.showSnackBar(message, isError: true);
    } catch (e) {
      widget.showSnackBar('Something went wrong. Please try again.', isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Size size = MediaQuery.of(context).size;

    return SafeArea(
      child: Background(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 48),
          child: Column(
            children: [
              const Text(
                "Sign Up",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 30),
              ),
              SizedBox(height: size.height * 0.025),
              SvgPicture.asset(
                "assets/icons/signup.svg",
                height: size.height * 0.20,
              ),
              SizedBox(height: size.height * 0.025),
              RoundedInputTextField(
                hintText: "Your Name",
                onChanged: (_) {},
                icon: Icons.person,
                controller: widget.nameController,
              ),
              RoundedInputTextField(
                hintText: "Example@gmail.com",
                onChanged: (_) {},
                icon: Icons.email,
                controller: widget.emailController,
              ),
              RoundedPasswordField(
                onChanged: (_) {},
                controller: widget.passwordController,
              ),
              RoundedPasswordField(
                onChanged: (_) {},
                controller: widget.confirmPasswordController,
                hintText: "Confirm Password",
              ),
              RoundedButton(
                text: _isLoading ? "Signing Up..." : "Sign Up",
                press: _isLoading ? () {} : () => _register(context),

              ),
              SizedBox(height: size.height * 0.015),
              AlreadyHaveAnAcountCheck(
                login: false,
                press: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const LoginScreen(),
                  ),
                ),
              ),
              const OrDivider(),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 20,
                runSpacing: 10,
                children: [
                  SocalIcon(
                    iconSrc: "assets/icons/facebook.svg",
                    press: () {},
                    iconColor: const Color(0xFF4267B2),
                  ),
                  SocalIcon(
                    iconSrc: "assets/icons/twitter.svg",
                    press: () {},
                    iconColor: const Color(0xFF1DA1F2),
                  ),
                  SocalIcon(
                    iconSrc: "assets/icons/google-plus.svg",
                    press: () {},
                    iconColor: const Color(0xFFEA4335),
                  ),
                ],
              ),
              const SizedBox(height: 48),
            ],
          ),
        ),
      ),
    );
  }
}
