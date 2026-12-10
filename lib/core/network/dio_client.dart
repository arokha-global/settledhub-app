import 'package:dio/dio.dart';

import '../config/env_config.dart';
import 'interceptors/auth_interceptor.dart';
import 'interceptors/csrf_interceptor.dart';
import 'interceptors/error_interceptor.dart';

Dio createDio() {
  final dio = Dio(BaseOptions(
    baseUrl: EnvConfig.apiBaseUrl,
    connectTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 30),
    headers: {'Accept': 'application/json'},
  ));
  dio.interceptors.addAll([
    AuthInterceptor(),
    CsrfInterceptor(),
    ErrorInterceptor(),
  ]);
  return dio;
}

/// Singleton Dio instance shared by every repository.
final Dio dioClient = createDio();
