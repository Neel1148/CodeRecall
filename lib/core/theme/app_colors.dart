import 'package:flutter/material.dart';

/// Neo-brutalism color palette inspired by the warm cream + coral + ink-black design.
abstract final class AppColors {
  static const Color background = Color(0xFFFFF0C2);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color card = Color(0xFFFFFFFF);
  static const Color border = Color(0xFF111111);

  static const Color accent = Color(0xFFFF7A50);
  static const Color secondary = Color(0xFF38BDF8);
  static const Color success = Color(0xFF22C55E);
  static const Color error = Color(0xFFEF4444);

  static const Color text = Color(0xFF111111);
  static const Color muted = Color(0xFF52525B);
  static const Color trackBg = Color(0xFFE4E4E7);
}

/// Modern dark theme palette for the Programming Learning Academy.
abstract final class AppDarkColors {
  static const Color background = Color(0xFF0B1120);
  static const Color surface = Color(0xFF111827);
  static const Color card = Color(0xFF1E293B);
  static const Color border = Color(0xFF334155);

  static const Color accent = Color(0xFF38BDF8);
  static const Color secondary = Color(0xFFFF7A50);
  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);

  static const Color text = Color(0xFFF8FAFC);
  static const Color muted = Color(0xFF94A3B8);
  static const Color trackBg = Color(0xFF0F172A);
}
