import 'package:flutter/material.dart';

import '../constants/app_design_tokens.dart';

typedef _T = AppDesignTokens;

/// Mirrors settledhub.com (globals.css): white surfaces, navy text,
/// Harbour Blue (#0B3D91) primary buttons and links.
///
/// The website uses Nunito; add assets/fonts/Nunito.ttf and set [fontFamily]
/// to 'Nunito' to match it exactly. Until then the platform font is used.
class AppTheme {
  AppTheme._();

  static const String? fontFamily = null;

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: _T.colorPrimary,
      primary: _T.colorPrimary,
      onPrimary: Colors.white,
      secondary: _T.colorPrimaryHover,
      surface: _T.colorSurface,
      onSurface: _T.colorTextPrimary,
      error: _T.colorError,
    );
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(_T.radiusInput),
      borderSide: const BorderSide(color: _T.colorBorder),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: _T.colorBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: _T.colorBackground,
        foregroundColor: _T.colorTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: _T.colorTextPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: _T.colorTextPrimary),
        headlineSmall: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: _T.colorTextPrimary),
        titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _T.colorTextPrimary),
        titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _T.colorTextPrimary),
        bodyLarge: TextStyle(fontSize: 16, color: _T.colorTextPrimary, height: 1.45),
        bodyMedium: TextStyle(fontSize: 14, color: _T.colorTextSecondary, height: 1.45),
        bodySmall: TextStyle(fontSize: 12, color: _T.colorTextTertiary),
        labelLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: _T.colorSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: _T.colorPrimary, width: 1.6),
        ),
        errorBorder: inputBorder.copyWith(borderSide: const BorderSide(color: _T.colorError)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: _T.colorPrimary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_T.radiusInput)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: _T.colorPrimary,
          minimumSize: const Size.fromHeight(50),
          side: const BorderSide(color: _T.colorBorder),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_T.radiusInput)),
        ),
      ),
      cardTheme: CardThemeData(
        color: _T.colorSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_T.radiusCard),
          side: const BorderSide(color: _T.colorBorder),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: _T.colorPrimaryLight,
        labelStyle: const TextStyle(color: _T.colorPrimary, fontWeight: FontWeight.w600, fontSize: 12),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_T.radiusPill)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: _T.colorSurface,
        indicatorColor: _T.colorPrimaryLight,
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
      dividerTheme: const DividerThemeData(color: _T.colorBorder, space: 1),
    );
  }
}
