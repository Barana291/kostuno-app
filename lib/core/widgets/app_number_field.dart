import 'package:flutter/material.dart';

class AppNumberField extends StatelessWidget {
  const AppNumberField({
    required this.controller,
    required this.label,
    required this.suffix,
    required this.hint,
    this.validator,
    this.errorText,
    this.onChanged,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String suffix;
  final String hint;
  final String? Function(String?)? validator;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      onChanged: onChanged,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: AppInputUnit(suffix),
        suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        hintText: hint,
        errorText: errorText,
      ),
    );
  }
}

class AppInputUnit extends StatelessWidget {
  const AppInputUnit(this.unit, {super.key});

  final String unit;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Einheit $unit',
      child: Padding(
        padding: const EdgeInsets.only(left: 8, right: 16),
        child: Text(
          unit,
          maxLines: 1,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
