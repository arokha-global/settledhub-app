import 'package:dio/dio.dart';

import 'dio_client.dart';
import 'interceptors/error_interceptor.dart';

/// Error thrown by [ApiClient]. [message] is safe to show to the user;
/// [code] is the backend's error code (e.g. `DUPLICATE_EMAIL`).
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.code, this.retryAfterSeconds});

  final String message;
  final int? statusCode;
  final String? code;
  final int? retryAfterSeconds;

  @override
  String toString() => message;
}

/// Thin wrapper over the shared Dio instance: returns the decoded body and
/// turns every failure into an [ApiException] with a user-facing message.
class ApiClient {
  ApiClient([Dio? dio]) : _dio = dio ?? dioClient;

  final Dio _dio;

  static final ApiClient instance = ApiClient();

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _run(() => _dio.get(path, queryParameters: _clean(query)));

  Future<dynamic> post(String path, {Object? data, Map<String, dynamic>? query}) =>
      _run(() => _dio.post(path, data: data, queryParameters: _clean(query)));

  Future<dynamic> put(String path, {Object? data}) => _run(() => _dio.put(path, data: data));

  Future<dynamic> patch(String path, {Object? data}) => _run(() => _dio.patch(path, data: data));

  Future<dynamic> delete(String path, {Object? data}) => _run(() => _dio.delete(path, data: data));

  /// Like [post] but returns the whole response (headers included), for login.
  Future<Response<dynamic>> postRaw(String path, {Object? data}) async {
    try {
      return await _dio.post(path, data: data);
    } on DioException catch (e) {
      throw _wrap(e);
    }
  }

  static Map<String, dynamic>? _clean(Map<String, dynamic>? q) {
    if (q == null) return null;
    final out = <String, dynamic>{};
    q.forEach((k, v) {
      if (v == null) return;
      if (v is String && v.trim().isEmpty) return;
      out[k] = v;
    });
    return out;
  }

  static ApiException _wrap(DioException e) => ApiException(
        ErrorInterceptor.userMessage(e),
        statusCode: e.response?.statusCode,
        code: ErrorInterceptor.backendCode(e),
        retryAfterSeconds: ErrorInterceptor.retryAfterSeconds(e),
      );

  Future<dynamic> _run(Future<Response<dynamic>> Function() call) async {
    try {
      final res = await call();
      return res.data;
    } on DioException catch (e) {
      throw _wrap(e);
    }
  }
}
