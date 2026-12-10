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

  static bool get isDev => env == 'dev';
  static bool get isStaging => env == 'staging';
  static bool get isProduction => env == 'production';
}
