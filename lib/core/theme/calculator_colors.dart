import 'package:flutter/material.dart';

class CalculatorColors {
  const CalculatorColors._();

  static ({Color background, Color foreground}) fuel(Brightness brightness) =>
      brightness == Brightness.light
      ? (
          background: const Color(0xFFDCEBFA),
          foreground: const Color(0xFF174F7A),
        )
      : (
          background: const Color(0xFF233F56),
          foreground: const Color(0xFFB8DAF5),
        );

  static ({Color background, Color foreground}) electricity(
    Brightness brightness,
  ) => brightness == Brightness.light
      ? (
          background: const Color(0xFFFFE9B0),
          foreground: const Color(0xFF694C00),
        )
      : (
          background: const Color(0xFF51431F),
          foreground: const Color(0xFFFFDC83),
        );

  static ({Color background, Color foreground}) heating(
    Brightness brightness,
  ) => brightness == Brightness.light
      ? (
          background: const Color(0xFFFFDDD2),
          foreground: const Color(0xFF8A2E16),
        )
      : (
          background: const Color(0xFF593127),
          foreground: const Color(0xFFFFC2AE),
        );

  static ({Color background, Color foreground}) subscription(
    Brightness brightness,
  ) => brightness == Brightness.light
      ? (
          background: const Color(0xFFEADFFA),
          foreground: const Color(0xFF58357A),
        )
      : (
          background: const Color(0xFF413350),
          foreground: const Color(0xFFDCC2F5),
        );

  static ({Color background, Color foreground}) general(
    Brightness brightness,
  ) => brightness == Brightness.light
      ? (
          background: const Color(0xFFDDEEE7),
          foreground: const Color(0xFF245B46),
        )
      : (
          background: const Color(0xFF28473B),
          foreground: const Color(0xFFB8E2D0),
        );
}
