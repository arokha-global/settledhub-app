/// Business constants mirrored from the website so app and site say the same thing.
class AppConfig {
  AppConfig._();

  static const String appName = 'SettledHub';
  static const String websiteUrl = 'https://settledhub.com';
  static const String androidPackage = 'com.settledhub.app';

  static const String termsUrl = '$websiteUrl/terms';
  static const String privacyUrl = '$websiteUrl/privacy';
  static const String contactUrl = '$websiteUrl/contact';

  /// Backend rule (SignupDto / CredentialsDto).
  static const int minPasswordLength = 8;
  static const int maxNameLength = 100;
  static const int maxBioLength = 500;

  /// Page size for public list endpoints.
  static const int pageSize = 20;

  /// Website path for a listing, used by "Share" and "Open on website".
  static String accommodationUrl(String id) => '$websiteUrl/accommodation/$id';
}
