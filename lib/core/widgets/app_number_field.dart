import 'package:flutter/material.dart';

class AppNumberField extends StatelessWidget {
  const AppNumberField({
    required this.controller,
    required this.label,
    required this.suffix,
    required this.hint,
    required this.validator,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String suffix;
  final String hint;
  final String? Function(String?) validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
        hintText: hint,
      ),
    );
  }
}
