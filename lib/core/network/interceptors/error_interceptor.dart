import 'package:dio/dio.dart';

/// Turns a failed request into a message that is safe to show to the user.
///
/// SettledHub's HttpExceptionFilter answers `{ error: { code, message, fields? } }`;
/// class-validator failures may also arrive as `{ message: [..] }`.
class ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) => handler.next(err);

  static String userMessage(DioException err) => _messageFrom(err);

  /// The backend's error code, e.g. `DUPLICATE_EMAIL`.
  static String? backendCode(DioException err) {
    final data = err.response?.data;
    if (data is! Map) return null;
    final error = data['error'];
    if (error is Map && error['code'] is String) return error['code'] as String;
    return data['code'] is String ? data['code'] as String : null;
  }

  static int? retryAfterSeconds(DioException err) {
    final data = err.response?.data;
    if (data is! Map) return null;
    final error = data['error'];
    final v = error is Map ? error['retryAfterSeconds'] : null;
    return v is num && v > 0 ? v.ceil() : null;
  }

  static String? backendMessage(DioException err) {
    final data = err.response?.data;
    if (data is! Map) return null;
    final error = data['error'];
    final m = error is Map ? error['message'] : data['message'];
    if (m is String && m.isNotEmpty) return m;
    if (m is List && m.isNotEmpty) return m.join('\n');
    return null;
  }

  static String? _fieldsMessage(dynamic data) {
    if (data is! Map) return null;
    final error = data['error'];
    final fields = error is Map ? error['fields'] : null;
    if (fields is! Map || fields.isEmpty) return null;
    return fields.values.map((v) => v is List ? v.join(', ') : '$v').join('\n');
  }

  static String _messageFrom(DioException err) {
    final status = err.response?.statusCode;

    final fields = _fieldsMessage(err.response?.data);
    if (fields != null) return fields;

    final message = backendMessage(err);
    if (status == 429) return 'Too many attempts. Please wait a minute and try again.';
    if (message != null && !(status != null && status >= 500)) return message;

    switch (status) {
      case 400:
        return 'Invalid request. Please check your input.';
      case 401:
        return 'Please sign in again.';
      case 403:
        return 'You do not have permission to do that.';
      case 404:
        return 'Not found.';
      case 409:
        return message ?? 'That already exists.';
      case 500:
      case 502:
      case 503:
      case 504:
        return 'Server error. Please try again later.';
    }

    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.sendTimeout) {
      return 'Connection timeout. Check your network.';
    }
    if (err.type == DioExceptionType.connectionError) return 'No internet connection.';
    return 'Something went wrong. Please try again.';
  }
}
