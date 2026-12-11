import 'package:flutter/material.dart';

/// The website's light and dark palettes; read it with `context.colors`.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.primary,
    required this.primaryLight,
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.sand,
    required this.mint,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.border,
    required this.success,
    required this.successLight,
    required this.warning,
    required this.warningLight,
    required this.warningBorder,
    required this.error,
    required this.errorLight,
    required this.onPrimary,
  });

  final Color primary;
  final Color primaryLight;
  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color sand;
  final Color mint;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color border;
  final Color success;
  final Color successLight;
  final Color warning;
  final Color warningLight;
  final Color warningBorder;
  final Color error;
  final Color errorLight;
  final Color onPrimary;

  static const light = AppColors(
    primary: Color(0xFF0B3D91),
    primaryLight: Color(0xFFEEF3FB),
    background: Color(0xFFF7F8FA),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF1F5F9),
    sand: Color(0xFFFAF8F4),
    mint: Color(0xFFEEF7F1),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF334155),
    textTertiary: Color(0xFF475569),
    border: Color(0xFFE2E8F0),
    success: Color(0xFF15803D),
    successLight: Color(0xFFDCFCE7),
    warning: Color(0xFFB45309),
    warningLight: Color(0xFFFFFBEB),
    warningBorder: Color(0x47B45309),
    error: Color(0xFFB91C1C),
    errorLight: Color(0x14B91C1C),
    onPrimary: Color(0xFFFFFFFF),
  );

  static const dark = AppColors(
    primary: Color(0xFF3B82F6),
    primaryLight: Color(0x473B82F6),
    background: Color(0xFF0F172A),
    surface: Color(0xFF1E293B),
    surfaceMuted: Color(0xFF273449),
    sand: Color(0xFF141C2B),
    mint: Color(0x144ADE80),
    textPrimary: Color(0xFFF1F5F9),
    textSecondary: Color(0xFFCBD5E1),
    textTertiary: Color(0xFF94A3B8),
    border: Color(0xFF334155),
    success: Color(0xFF4ADE80),
    successLight: Color(0x2E15803D),
    warning: Color(0xFFF59E0B),
    warningLight: Color(0x2EB45309),
    warningBorder: Color(0x66F59E0B),
    error: Color(0xFFF87171),
    errorLight: Color(0x29B91C1C),
    onPrimary: Color(0xFFFFFFFF),
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      primary: c(primary, other.primary),
      primaryLight: c(primaryLight, other.primaryLight),
      background: c(background, other.background),
      surface: c(surface, other.surface),
      surfaceMuted: c(surfaceMuted, other.surfaceMuted),
      sand: c(sand, other.sand),
      mint: c(mint, other.mint),
      textPrimary: c(textPrimary, other.textPrimary),
      textSecondary: c(textSecondary, other.textSecondary),
      textTertiary: c(textTertiary, other.textTertiary),
      border: c(border, other.border),
      success: c(success, other.success),
      successLight: c(successLight, other.successLight),
      warning: c(warning, other.warning),
      warningLight: c(warningLight, other.warningLight),
      warningBorder: c(warningBorder, other.warningBorder),
      error: c(error, other.error),
      errorLight: c(errorLight, other.errorLight),
      onPrimary: c(onPrimary, other.onPrimary),
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>() ?? AppColors.light;
}
