import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Secure storage for the session JWT, CSRF token and cached profile
/// (iOS Keychain, Android Keystore).
class SecureStorage {
  SecureStorage([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  final FlutterSecureStorage _storage;

  static const _keyAccessToken = 'access_token';
  static const _keyCsrfToken = 'csrf_token';
  static const _keyProfile = 'profile_json';

  Future<String?> getAccessToken() => _storage.read(key: _keyAccessToken);
  Future<void> setAccessToken(String value) => _storage.write(key: _keyAccessToken, value: value);

  Future<String?> getCsrfToken() => _storage.read(key: _keyCsrfToken);
  Future<void> setCsrfToken(String value) => _storage.write(key: _keyCsrfToken, value: value);

  /// The signed-in account from GET /v1/users/me.
  Future<Map<String, dynamic>?> getProfile() async {
    final raw = await _storage.read(key: _keyProfile);
    if (raw == null) return null;
    try {
      final v = jsonDecode(raw);
      return v is Map<String, dynamic> ? v : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> setProfile(Map<String, dynamic> value) =>
      _storage.write(key: _keyProfile, value: jsonEncode(value));

  Future<void> clearSession() async {
    await _storage.delete(key: _keyAccessToken);
    await _storage.delete(key: _keyCsrfToken);
    await _storage.delete(key: _keyProfile);
  }

  Future<void> clearAll() => _storage.deleteAll();
}
