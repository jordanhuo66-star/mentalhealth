import 'package:flutter/material.dart';
import 'package:frondend/constants.dart';

import 'rounded_input_text_field.dart';

class RoundedPasswordField extends StatefulWidget {
  const RoundedPasswordField({
    super.key,
    required this.onChanged,
    required this.controller,
    this.hintText = "Password", // ✅ 新增：默认提示为 Password
  });

  final ValueChanged<String> onChanged;
  final TextEditingController controller;
  final String hintText; // ✅ 新增：可配置的提示文字

  @override
  State<RoundedPasswordField> createState() => _RoundedPasswordFieldState();
}

class _RoundedPasswordFieldState extends State<RoundedPasswordField> {
  bool _obscureText = true;

  void _toggleVisibility() {
    setState(() {
      _obscureText = !_obscureText;
    });
  }

  @override
  Widget build(BuildContext context) {
    return TextFieldContainer(
      child: TextField(
        controller: widget.controller,
        obscureText: _obscureText,
        onChanged: widget.onChanged,
        decoration: InputDecoration(
          hintText: widget.hintText, // ✅ 修改：使用传入的 hintText
          icon: const Icon(
            Icons.lock,
            color: cPrimaryColor,
          ),
          suffixIcon: IconButton(
            icon: Icon(
              _obscureText ? Icons.visibility : Icons.visibility_off,
              color: cPrimaryColor,
            ),
            onPressed: _toggleVisibility,
          ),
          border: InputBorder.none,
        ),
      ),
    );
  }
}
