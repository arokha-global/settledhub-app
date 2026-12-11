import 'package:flutter/foundation.dart';

/// Environment config, set at build time with --dart-define, e.g.
///
///   flutter build appbundle --release \
///     --dart-define=ENV=production \
///     --dart-define=API_BASE_URL=https://settledhub.com/api
///
/// The website (Next.js) forwards /api/v1/* and /api/auth/* to the NestJS
/// backend unchanged, so the site's own /api works as the app's base URL.
/// Point API_BASE_URL straight at the backend (…/api) to skip the hop.
class EnvConfig {
  EnvConfig._();

  static const String env = String.fromEnvironment('ENV', defaultValue: 'dev');

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://settledhub.com/api',
  );

  // OAuth "Web application" client ID, the same value as the backend's GOOGLE_CLIENT_ID.
  // Android returns no ID token without it. Public, never the client secret.
  static const String googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

  // OAuth "iOS" client ID (bundle com.settledhub.app). When set, also add its reversed ID
  // (com.googleusercontent.apps.<...>) as a URL scheme in ios/Runner/Info.plist, or the sheet crashes.
  static const String googleIosClientId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');

  /// Shows "Continue with Google". Off until POST /auth/google/mobile is live and the client IDs are set.
  static bool get googleSignInEnabled =>
      googleWebClientId.isNotEmpty &&
      (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS || googleIosClientId.isNotEmpty);

  static bool get isDev => env == 'dev';
  static bool get isStaging => env == 'staging';
  static bool get isProduction => env == 'production';
}
