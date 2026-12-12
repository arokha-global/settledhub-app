import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:settledhub_app/core/network/api_client.dart';
import 'package:settledhub_app/core/network/api_endpoints.dart';
import 'package:settledhub_app/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:settledhub_app/features/auth/data/models/login_code_models.dart';

class _Reply {
  const _Reply(this.status, this.body, {this.cookies = const []});
  final int status;
  final Map<String, dynamic> body;
  final List<String> cookies;
}

/// Answers each path with a canned contract response and records the request bodies.
class _ContractAdapter implements HttpClientAdapter {
  _ContractAdapter(this.replies);

  final Map<String, _Reply> replies;
  final Map<String, dynamic> sent = {};

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    sent[options.path] = options.data;
    final r = replies[options.path]!;
    return ResponseBody.fromString(
      jsonEncode(r.body),
      r.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        if (r.cookies.isNotEmpty) 'set-cookie': r.cookies,
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const _session = 'sh.session=jwt-abc; Path=/; HttpOnly; SameSite=Lax';
const _csrf = 'sh.csrf=csrf-xyz; Path=/; SameSite=Lax';

(AuthRemoteDataSource, _ContractAdapter) _remote(Map<String, _Reply> replies) {
  final adapter = _ContractAdapter(replies);
  final dio = Dio(BaseOptions(baseUrl: 'https://qa.settledhub.com/api'))..httpClientAdapter = adapter;
  return (AuthRemoteDataSource(ApiClient(dio)), adapter);
}

void main() {
  test('login-code endpoints need no CSRF token', () {
    expect(ApiEndpoints.isCsrfExempt(ApiEndpoints.loginCodeRequest), isTrue);
    expect(ApiEndpoints.isCsrfExempt(ApiEndpoints.loginCodeVerify), isTrue);
    expect(ApiEndpoints.isCsrfExempt(ApiEndpoints.signupComplete), isTrue);
    expect(ApiEndpoints.isAuthPath(ApiEndpoints.signupComplete), isTrue);
  });

  test('request sends identifier and country code, reads the challenge', () async {
    final (remote, adapter) = _remote({
      ApiEndpoints.loginCodeRequest: const _Reply(200, {
        'data': {
          'requestId': 'req-1',
          'channel': 'WHATSAPP',
          'sentTo': '+91 •••••3210',
          'isNewAccount': true,
          'expiresInMinutes': 5,
        },
      }),
    });
    final challenge = await remote.requestLoginCode(identifier: '98765 43210', countryCode: '+91');
    expect(adapter.sent[ApiEndpoints.loginCodeRequest], {'identifier': '98765 43210', 'countryCode': '+91'});
    expect(challenge.channel, LoginChannel.whatsapp);
    expect(challenge.sentTo, '+91 •••••3210');
    expect(challenge.isNewAccount, isTrue);
  });

  test('verify for an existing account reads the session cookie', () async {
    final (remote, adapter) = _remote({
      ApiEndpoints.loginCodeVerify: const _Reply(200, {
        'data': {
          'isNewAccount': false,
          'user': {'id': 'u1', 'name': 'Asha'},
          'url': '/',
        },
      }, cookies: [_session, _csrf]),
    });
    final res = await remote.verifyLoginCode(requestId: 'req-1', code: '123456');
    expect(adapter.sent[ApiEndpoints.loginCodeVerify], {'requestId': 'req-1', 'code': '123456'});
    expect(res.tokens?.sessionToken, 'jwt-abc');
    expect(res.tokens?.csrfToken, 'csrf-xyz');
    expect(res.signup, isNull);
  });

  test('verify for a new account returns the sign-up token without a cookie', () async {
    final (remote, _) = _remote({
      ApiEndpoints.loginCodeVerify: const _Reply(200, {
        'data': {'isNewAccount': true, 'signupToken': 'tok', 'identifierType': 'EMAIL', 'identifier': 'a@b.co'},
      }),
    });
    final res = await remote.verifyLoginCode(requestId: 'req-1', code: '123456');
    expect(res.tokens, isNull);
    expect(res.signup, const PendingSignup(signupToken: 'tok', identifierType: IdentifierType.email, identifier: 'a@b.co'));
  });

  test('signup/complete reads the session cookie from the 201', () async {
    final (remote, adapter) = _remote({
      ApiEndpoints.signupComplete: const _Reply(201, {
        'data': {'isNewAccount': true, 'user': {}, 'url': '/onboarding'},
      }, cookies: ['__Host-sh.session=jwt-new; Path=/; Secure; HttpOnly']),
    });
    final tokens = await remote.completeSignup(
      const SignupDetails(signupToken: 'tok', name: 'Asha Patel', contactEmail: 'a@b.co'),
    );
    expect(tokens.sessionToken, 'jwt-new');
    expect(adapter.sent[ApiEndpoints.signupComplete], {
      'signupToken': 'tok',
      'name': 'Asha Patel',
      'contactEmail': 'a@b.co',
      'consentAccepted': true,
    });
  });

  test('error codes come through on ApiException', () async {
    final (remote, _) = _remote({
      ApiEndpoints.signupComplete: const _Reply(401, {
        'success': false,
        'error': {'code': 'SIGNUP_EXPIRED', 'message': 'Your sign-up session expired'},
      }),
    });
    await expectLater(
      remote.completeSignup(const SignupDetails(signupToken: 'tok', name: 'Asha')),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'SIGNUP_EXPIRED').having((e) => e.statusCode, 'status', 401)),
    );
  });
}
