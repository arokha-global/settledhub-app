import '../config/app_config.dart';

/// Form validators matching the backend DTOs (class-validator rules).
class Validators {
  Validators._();

  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static String? email(String? v) {
    final s = v?.trim() ?? '';
    if (s.isEmpty) return 'Enter your email';
    if (!_email.hasMatch(s)) return 'Please enter a valid email address';
    return null;
  }

  static String? password(String? v) {
    final s = v ?? '';
    if (s.isEmpty) return 'Enter your password';
    if (s.length < AppConfig.minPasswordLength) {
      return 'Password must be at least ${AppConfig.minPasswordLength} characters';
    }
    return null;
  }

  static String? name(String? v) {
    final s = v?.trim() ?? '';
    if (s.length < 2) return 'Name must be at least 2 characters';
    if (s.length > AppConfig.maxNameLength) return 'Name is too long';
    return null;
  }

  static String? required(String? v, [String label = 'This field']) =>
      (v?.trim().isEmpty ?? true) ? '$label is required' : null;

  static String? ukPhone(String? v) {
    final digits = (v ?? '').replaceAll(RegExp(r'[^\d+]'), '');
    if (digits.isEmpty) return 'Enter your phone number';
    if (digits.replaceAll('+', '').length < 10) return 'Enter a valid phone number';
    return null;
  }
}
