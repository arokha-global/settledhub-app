
import 'package:dio/dio.dart' show Response;

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json.dart';
import '../../../../core/network/session_cookies.dart';

/// Result of a credentials sign-in: the JWT and CSRF token the backend set as cookies.
class LoginTokens {
  const LoginTokens({required this.sessionToken, this.csrfToken});
  final String sessionToken;
  final String? csrfToken;
}

class AuthRemoteDataSource {
  AuthRemoteDataSource([ApiClient? api]) : _api = api ?? ApiClient.instance;

  final ApiClient _api;

  Future<LoginTokens> login({required String email, required String password}) async =>
      _tokens(await _api.postRaw(ApiEndpoints.login, data: {'email': email, 'password': password}));

  /// Native Google sign-in: the backend verifies [idToken] and sets the same session cookie as login.
  Future<LoginTokens> googleSignIn(String idToken) async =>
      _tokens(await _api.postRaw(ApiEndpoints.googleMobile, data: {'idToken': idToken}));

  LoginTokens _tokens(Response<dynamic> res) {
    final cookies = res.headers['set-cookie'];
    final token = SessionCookies.sessionToken(cookies);
    if (token == null) {
      throw ApiException('Sign-in worked but no session came back. Please try again.');
    }
    return LoginTokens(sessionToken: token, csrfToken: SessionCookies.csrfToken(cookies));
  }

  Future<String> register({
    required String name,
    required String email,
    required String password,
    String? university,
  }) async {
    final body = await _api.post(ApiEndpoints.signup, data: {
      'name': name,
      'email': email,
      'password': password,
      'university': ?university,
    });
    final data = J.map(J.unwrap(body));
    return J.str(data['message'], 'Account created. Please verify your email.');
  }

  Future<void> resendVerification(String email) =>
      _api.post(ApiEndpoints.resendVerifyEmail, data: {'email': email});

  Future<void> forgotPassword(String email) =>
      _api.post(ApiEndpoints.forgotPassword, data: {'email': email});

  /// GET /v1/users/me — `{ data: user | null }`.
  Future<Map<String, dynamic>?> me() async {
    final data = J.unwrap(await _api.get(ApiEndpoints.me));
    return data is Map ? J.map(data) : null;
  }

  Future<void> signout() => _api.post(ApiEndpoints.signout);
}
