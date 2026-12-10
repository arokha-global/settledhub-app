/// The backend signs users in by setting cookies (sh.session / __Host-sh.session
/// for the JWT, sh.csrf for the CSRF token) rather than returning a token in the
/// body. Its JwtAuthGuard also accepts `Authorization: Bearer <jwt>`, so the app
/// reads the JWT out of Set-Cookie once and sends it as a bearer token after that.
class SessionCookies {
  SessionCookies._();

  /// Same order as ALL_SESSION_COOKIE_NAMES in backend auth/cookie.constants.ts.
  static const List<String> sessionNames = [
    '__Host-sh.session',
    'sh.session',
    '__Secure-next-auth.session-token',
    'next-auth.session-token',
  ];

  static const String csrfName = 'sh.csrf';

  /// `name=value` pairs from Set-Cookie headers (attributes dropped).
  /// Expired / cleared cookies (empty value) are skipped.
  static Map<String, String> parse(Iterable<String>? setCookieHeaders) {
    final out = <String, String>{};
    if (setCookieHeaders == null) return out;
    for (final header in setCookieHeaders) {
      // Some proxies fold several cookies into one header separated by ", ".
      for (final part in _splitFolded(header)) {
        final first = part.split(';').first.trim();
        final eq = first.indexOf('=');
        if (eq <= 0) continue;
        final name = first.substring(0, eq).trim();
        final value = first.substring(eq + 1).trim();
        if (value.isEmpty) continue;
        out[name] = Uri.decodeComponent(value);
      }
    }
    return out;
  }

  static String? sessionToken(Iterable<String>? setCookieHeaders) {
    final cookies = parse(setCookieHeaders);
    for (final n in sessionNames) {
      final v = cookies[n];
      if (v != null && v.isNotEmpty) return v;
    }
    return null;
  }

  static String? csrfToken(Iterable<String>? setCookieHeaders) => parse(setCookieHeaders)[csrfName];

  // "a=1; Expires=Wed, 21 Oct 2026 07:28:00 GMT, b=2" -> ["a=1; Expires=Wed, 21 Oct …", "b=2"]
  static Iterable<String> _splitFolded(String header) {
    return header.split(RegExp(r',(?=\s*[A-Za-z0-9_.\-]+=)'));
  }
}
