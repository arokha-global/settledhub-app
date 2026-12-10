/// Central route path constants. Paths follow the website where one exists
/// (/accommodation/:id, /dashboard, /dashboard/messages …) so links can be shared.
class RouteNames {
  RouteNames._();

  static const String splash = '/';

  // Auth (website: /signin, /signup, /verify-email, /forgot-password)
  static const String signIn = '/signin';
  static const String signUp = '/signup';
  static const String verifyEmail = '/verify-email';
  static const String forgotPassword = '/forgot-password';

  // Tabs
  static const String accommodation = '/accommodation';
  static const String dashboard = '/dashboard';
  static const String messages = '/dashboard/messages';
  static const String profile = '/dashboard/profile';

  // Pushed screens
  static const String accommodationDetail = '/accommodation/:id';
  static const String notifications = '/dashboard/notifications';
  static const String editProfile = '/dashboard/profile/edit';

  static String accommodationDetailPath(String id) => '/accommodation/$id';

  /// Sign-in that returns to [from] afterwards.
  static String signInFrom(String from) => '$signIn?from=${Uri.encodeQueryComponent(from)}';

  static bool isAuthPath(String path) =>
      path == splash ||
      path == signIn ||
      path == signUp ||
      path == verifyEmail ||
      path == forgotPassword;

  /// Screens anyone can open without an account (like the website's public pages).
  static bool isPublicPath(String path) =>
      isAuthPath(path) || path == accommodation || path.startsWith('$accommodation/');
}
