import 'dart:convert';

import 'package:dio/dio.dart';

import '../../session/session_events.dart';
import '../../storage/secure_storage.dart';
import '../api_endpoints.dart';

/// Attaches the session JWT as a bearer token.
///
/// The SettledHub backend has no refresh token: a session lasts as long as the
/// JWT (sessionMaxAgeSecForRoles). When it has expired, or a protected call
/// answers 401, the session is cleared and [SessionEvents] tells the UI to
/// send the user back to sign in.
class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor([SecureStorage? storage]) : _storage = storage ?? SecureStorage();

  final SecureStorage _storage;

  static const _expirySkew = Duration(seconds: 30);

  static bool isExpired(String jwt, [DateTime? now]) {
    final exp = expiry(jwt);
    if (exp == null) return false;
    return !(now ?? DateTime.now()).isBefore(exp.subtract(_expirySkew));
  }

  static DateTime? expiry(String jwt) {
    try {
      final parts = jwt.split('.');
      if (parts.length != 3) return null;
      final payload = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
      final exp = payload is Map ? payload['exp'] : null;
      if (exp is! num) return null;
      return DateTime.fromMillisecondsSinceEpoch((exp * 1000).round());
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    try {
      if (!ApiEndpoints.isAuthPath(options.path)) {
        final token = await _storage.getAccessToken();
        if (token != null && token.isNotEmpty) {
          if (isExpired(token)) {
            // Public endpoints still work signed out; protected ones will 401.
            await _expireSession();
          } else {
            options.headers['Authorization'] = 'Bearer $token';
          }
        }
      }
    } catch (_) {
      // Storage failures must not leave the request (and the queue behind it) hanging.
    }
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final req = err.requestOptions;
    final sentToken = req.headers['Authorization'] != null;
    if (err.response?.statusCode == 401 && sentToken && !ApiEndpoints.isAuthPath(req.path)) {
      await _expireSession();
    }
    handler.next(err);
  }

  Future<void> _expireSession() async {
    await _storage.clearSession();
    SessionEvents.instance.expired();
  }
}
