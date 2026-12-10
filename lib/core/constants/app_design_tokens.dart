import 'package:flutter/material.dart';

/// Design tokens copied from the website (tailwind.config.ts `brand` + globals.css).
class AppDesignTokens {
  AppDesignTokens._();

  // Harbour Blue (primary / CTA)
  static const Color colorPrimary = Color(0xFF0B3D91);
  static const Color colorPrimaryHover = Color(0xFF093278);
  static const Color colorPrimaryDark = Color(0xFF061F4A);
  static const Color colorPrimaryLight = Color(0xFFEEF3FB);
  static const Color colorPrimary100 = Color(0xFFD9E4F7);

  // Navy text
  static const Color colorTextPrimary = Color(0xFF0F172A);
  static const Color colorTextSecondary = Color(0xFF334155);
  static const Color colorTextTertiary = Color(0xFF64748B);

  // Surfaces
  static const Color colorBackground = Color(0xFFFFFFFF);
  static const Color colorSurface = Color(0xFFFFFFFF);
  static const Color colorSurfaceMuted = Color(0xFFF1F5F9);
  static const Color colorBorder = Color(0xFFE2E8F0);

  // Status
  static const Color colorSuccess = Color(0xFF15803D);
  static const Color colorSuccessLight = Color(0xFFDCFCE7);
  static const Color colorWarning = Color(0xFFB45309);
  static const Color colorWarningLight = Color(0xFFFFFBEB);
  static const Color colorError = Color(0xFFB91C1C);

  // Shape and spacing
  static const double radiusInput = 12;
  static const double radiusCard = 16;
  static const double radiusPill = 999;
  static const double space1 = 4;
  static const double space2 = 8;
  static const double space3 = 12;
  static const double space4 = 16;
  static const double space5 = 20;
  static const double space6 = 24;
}
