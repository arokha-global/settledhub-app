import 'package:flutter/material.dart';

/// Design tokens copied from the website (src/styles/globals.css on the qa branch).
/// Theme-dependent colours live in [AppColors]; these do not change with dark mode.
class AppDesignTokens {
  AppDesignTokens._();

  // Harbour Blue (primary / CTA)
  static const Color colorPrimary = Color(0xFF0B3D91);
  static const Color colorPrimaryHover = Color(0xFF093278);
  static const Color colorPrimaryDark = Color(0xFF061F4A);
  static const Color colorPrimaryLight = Color(0xFFEEF3FB);
  static const Color colorPrimary100 = Color(0xFFD9E4F7);

  // Shape and spacing
  static const double radiusInput = 10;
  static const double radiusCard = 22;
  static const double radiusPill = 999;
  static const double space1 = 4;
  static const double space2 = 8;
  static const double space3 = 12;
  static const double space4 = 16;
  static const double space5 = 20;
  static const double space6 = 24;
}
