import 'package:dio/dio.dart';

import '../../config/env_config.dart';
import '../../storage/secure_storage.dart';
import '../api_endpoints.dart';
import '../session_cookies.dart';

/// Satisfies the backend's double-submit CSRF check (common/middleware/csrf.middleware.ts):
/// every POST/PUT/PATCH/DELETE outside the exempt list must send the same token
/// in the `sh.csrf` cookie and the `x-csrf-token` header.
///
/// The token comes from login's Set-Cookie, or from GET /auth/csrf when missing.
/// A 403 "Invalid or missing CSRF token" (cookie expired after 1 hour) gets one
/// fresh token and one retry.
class CsrfInterceptor extends QueuedInterceptor {
  CsrfInterceptor([SecureStorage? storage, Dio? plainDio])
      : _storage = storage ?? SecureStorage(),
        _plain = plainDio ??
            Dio(BaseOptions(
              baseUrl: EnvConfig.apiBaseUrl,
              connectTimeout: const Duration(seconds: 30),
              receiveTimeout: const Duration(seconds: 30),
            ));

  final SecureStorage _storage;

  /// Interceptor-free client for fetching tokens and retrying.
  final Dio _plain;

  static const _mutating = {'POST', 'PUT', 'PATCH', 'DELETE'};
  static const _retriedKey = 'csrf_retried';
  static const header = 'x-csrf-token';

  static bool needsToken(RequestOptions o) =>
      _mutating.contains(o.method.toUpperCase()) && !ApiEndpoints.isCsrfExempt(o.path);

  static bool isCsrfFailure(DioException err) {
    if (err.response?.statusCode != 403) return false;
    return err.response?.data.toString().toLowerCase().contains('csrf') ?? false;
  }

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    try {
      if (needsToken(options)) {
        var token = await _storage.getCsrfToken();
        if (token == null || token.isEmpty) token = await _fetchToken();
        if (token != null) _apply(options, token);
      }
    } catch (_) {
      // Let the request go; the server's 403 will trigger a retry below.
    }
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final req = err.requestOptions;
    if (!isCsrfFailure(err) || req.extra[_retriedKey] == true || !needsToken(req)) {
      return handler.next(err);
    }
    try {
      final token = await _fetchToken();
      if (token == null) return handler.next(err);
      _apply(req, token);
      req.extra[_retriedKey] = true;
      // A multipart body can only be sent once; resend a fresh copy.
      if (req.data is FormData) req.data = (req.data as FormData).clone();
      handler.resolve(await _plain.fetch<dynamic>(req));
    } on DioException catch (e) {
      handler.next(e);
    } catch (_) {
      handler.next(err);
    }
  }

  Future<String?> _fetchToken() async {
    final res = await _plain.get<dynamic>(ApiEndpoints.csrf);
    final body = res.data;
    final fromBody = body is Map && body['data'] is Map ? body['data']['csrfToken'] : null;
    final token = fromBody is String && fromBody.isNotEmpty
        ? fromBody
        : SessionCookies.csrfToken(res.headers[Headers.setCookieHeader]);
    if (token != null) await _storage.setCsrfToken(token);
    return token;
  }

  static void _apply(RequestOptions o, String token) {
    o.headers[header] = token;
    final existing = o.headers['Cookie'] as String?;
    final cookie = '${SessionCookies.csrfName}=$token';
    o.headers['Cookie'] = existing == null || existing.isEmpty
        ? cookie
        : '${existing.replaceAll(RegExp('${RegExp.escape(SessionCookies.csrfName)}=[^;]*;?\\s*'), '')}; $cookie';
  }
}
