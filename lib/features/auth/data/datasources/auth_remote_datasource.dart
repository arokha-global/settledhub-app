import 'package:dio/dio.dart' show Response;

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json.dart';
import '../../../../core/network/session_cookies.dart';
import '../models/login_code_models.dart';

/// The JWT and CSRF token the backend set as cookies when it started a session.
class LoginTokens {
  const LoginTokens({required this.sessionToken, this.csrfToken});
  final String sessionToken;
  final String? csrfToken;
}

/// `login-code/verify`: [tokens] for an existing account, [signup] for a new one.
class VerifyCodeResponse {
  const VerifyCodeResponse.signedIn(LoginTokens this.tokens) : signup = null;
  const VerifyCodeResponse.newAccount(PendingSignup this.signup) : tokens = null;
  final LoginTokens? tokens;
  final PendingSignup? signup;
}

class AuthRemoteDataSource {
  AuthRemoteDataSource([ApiClient? api]) : _api = api ?? ApiClient.instance;

  final ApiClient _api;

  Future<LoginCodeChallenge> requestLoginCode({required String identifier, String? countryCode}) async {
    final body = await _api.post(
      ApiEndpoints.loginCodeRequest,
      data: {'identifier': identifier, 'countryCode': ?countryCode},
    );
    return LoginCodeChallenge.fromJson(J.map(J.unwrap(body)));
  }

  Future<VerifyCodeResponse> verifyLoginCode({required String requestId, required String code}) async {
    final res = await _api.postRaw(ApiEndpoints.loginCodeVerify, data: {'requestId': requestId, 'code': code});
    final data = J.map(J.unwrap(res.data));
    if (J.boolean(data['isNewAccount'])) return VerifyCodeResponse.newAccount(PendingSignup.fromJson(data));
    return VerifyCodeResponse.signedIn(_tokens(res));
  }

  Future<LoginTokens> completeSignup(SignupDetails details) async =>
      _tokens(await _api.postRaw(ApiEndpoints.signupComplete, data: details.toJson()));

  /// Native Google sign-in: the backend verifies [idToken] and sets the same session cookie.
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

  /// GET /v1/users/me — `{ data: user | null }`.
  Future<Map<String, dynamic>?> me() async {
    final data = J.unwrap(await _api.get(ApiEndpoints.me));
    return data is Map ? J.map(data) : null;
  }

  Future<void> signout() => _api.post(ApiEndpoints.signout);

  /// DELETE /v1/users/me: removes the account and everything it posted.
  Future<void> deleteAccount() => _api.delete(ApiEndpoints.me);
}
