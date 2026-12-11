import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_design_tokens.dart';

typedef _T = AppDesignTokens;

/// Mirrors the website's qa design: Harbour Blue actions, calm light surfaces,
/// Nunito, and a dark palette for the Light / Dark / System switch.
class AppTheme {
  AppTheme._();

  static const String fontFamily = 'Nunito';

  /// The website's DISPLAY_FONT (Fraunces, semibold) for page and listing headings.
  static const String displayFontFamily = 'Fraunces';

  static TextStyle display(double size, Color color) => TextStyle(
    fontFamily: displayFontFamily,
    fontFamilyFallback: const ['Georgia', 'serif'],
    fontSize: size,
    fontWeight: FontWeight.w600,
    color: color,
    height: 1.12,
    letterSpacing: -0.3,
  );

  static ThemeData get light => _build(AppColors.light, Brightness.light);
  static ThemeData get dark => _build(AppColors.dark, Brightness.dark);

  static ThemeData _build(AppColors c, Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: _T.colorPrimary,
      brightness: brightness,
      primary: c.primary,
      onPrimary: c.onPrimary,
      primaryContainer: c.primaryLight,
      onPrimaryContainer: c.primary,
      secondary: brightness == Brightness.light ? _T.colorPrimaryHover : c.primary,
      surface: c.surface,
      onSurface: c.textPrimary,
      onSurfaceVariant: c.textTertiary,
      surfaceContainerHighest: c.surfaceMuted,
      outline: c.border,
      outlineVariant: c.border,
      error: c.error,
    );
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(_T.radiusInput),
      borderSide: BorderSide(color: c.border),
    );
    final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(_T.radiusInput));
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: fontFamily,
      extensions: [c],
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      appBarTheme: AppBarTheme(
        backgroundColor: c.surface,
        foregroundColor: c.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        shadowColor: c.border,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: c.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
      ),
      textTheme: TextTheme(
        headlineLarge: display(32, c.textPrimary),
        headlineMedium: display(28, c.textPrimary),
        headlineSmall: display(23, c.textPrimary),
        titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: c.textPrimary),
        titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.textPrimary),
        titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.textPrimary),
        bodyLarge: TextStyle(fontSize: 16, color: c.textPrimary, height: 1.5),
        bodyMedium: TextStyle(fontSize: 14, color: c.textSecondary, height: 1.5),
        bodySmall: TextStyle(fontSize: 12, color: c.textTertiary, height: 1.4),
        labelLarge: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.textSecondary),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        hintStyle: TextStyle(color: c.textTertiary),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(borderSide: BorderSide(color: c.primary, width: 1.6)),
        errorBorder: inputBorder.copyWith(borderSide: BorderSide(color: c.error)),
        focusedErrorBorder: inputBorder.copyWith(borderSide: BorderSide(color: c.error, width: 1.6)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: c.onPrimary,
          minimumSize: const Size.fromHeight(50),
          shape: buttonShape,
          textStyle: TextStyle(fontFamily: fontFamily, fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.primary,
          backgroundColor: c.surface,
          minimumSize: const Size.fromHeight(50),
          side: BorderSide(color: c.border),
          shape: buttonShape,
          textStyle: TextStyle(fontFamily: fontFamily, fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.primary,
          shape: buttonShape,
          textStyle: TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w700),
        ),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: brightness == Brightness.light ? 2 : 0,
        shadowColor: const Color(0x33061F4A),
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(_T.radiusCard),
          side: BorderSide(color: c.border),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.primaryLight,
        selectedColor: c.primary,
        labelStyle: TextStyle(color: c.primary, fontWeight: FontWeight.w700, fontSize: 12),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_T.radiusPill)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: c.primaryLight,
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(color: s.contains(WidgetState.selected) ? c.primary : c.textTertiary),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => TextStyle(
            fontFamily: fontFamily,
            fontSize: 12,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
            color: s.contains(WidgetState.selected) ? c.primary : c.textTertiary,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(_T.radiusCard))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_T.radiusCard)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_T.radiusInput)),
      ),
      dividerTheme: DividerThemeData(color: c.border, space: 1),
    );
  }
}
