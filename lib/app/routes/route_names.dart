/// Central route path constants. Paths follow the website where one exists
/// (/accommodation/:id, /dashboard, /dashboard/messages …) so links can be shared.
class RouteNames {
  RouteNames._();

  static const String splash = '/';

  // Auth: one code-based screen; /signup is kept so old links still open it.
  static const String signIn = '/signin';
  static const String signUp = '/signup';

  // Tabs
  static const String accommodation = '/accommodation';
  static const String jobs = '/jobs';
  static const String marketplace = '/marketplace';
  static const String dashboard = '/dashboard';
  static const String profile = '/dashboard/profile';
  static const String onboarding = '/dashboard/onboarding';

  // Pushed screens
  static const String accommodationDetail = '/accommodation/:id';
  static const String jobDetail = '/jobs/:id';
  static const String jobApply = '/jobs/:id/apply';
  static const String marketplaceDetail = '/marketplace/:id';
  static const String messages = '/dashboard/messages';
  static const String notifications = '/dashboard/notifications';
  static const String disputes = '/dashboard/disputes';
  static const String partnerHub = '/dashboard/partner';
  static const String notificationPrefs = '/dashboard/notifications/preferences';
  static const String editProfile = '/dashboard/profile/edit';
  static const String saved = '/dashboard/saved';
  static const String myListings = '/dashboard/listings';
  static const String postAccommodation = '/dashboard/accommodation/new';
  static const String postMarketplace = '/dashboard/marketplace/new';
  static const String editAccommodation = '/dashboard/accommodation/:id/edit';
  static const String editMarketplace = '/dashboard/marketplace/:id/edit';
  static String editAccommodationPath(String id) => '/dashboard/accommodation/$id/edit';
  static String editMarketplacePath(String id) => '/dashboard/marketplace/$id/edit';

  // Explore hub and its modules (pushed over the tabs)
  static const String explore = '/explore';
  static const String webFallback = '/web';
  static const String unavailable = '/unavailable';
  static const String events = '/events';
  static const String eventDetail = '/events/:id';
  static const String localStores = '/local-stores';
  static const String localStoreDetail = '/local-stores/:slug';
  static const String storeClaim = '/local-stores/:slug/claim/:code';
  static const String carRentals = '/car-rentals';
  static const String carDetail = '/car-rentals/:id';
  static const String airportPickup = '/airport-pickup';
  static const String advisory = '/advisory';
  static const String blog = '/blog';
  static const String blogCategory = '/blog/category/:slug';
  static const String blogPost = '/blog/:slug';
  static const String adviserDetail = '/advisory/:id';
  static const String loans = '/loans';
  static const String loansGuide = '/loans/:guide';
  static const String airportPickupRequest = '/airport-pickup/request';

  static String accommodationDetailPath(String id) => '/accommodation/$id';
  static String partnerHomePath(int id, String location, int page) => Uri(
    path: '/accommodation/partner/$id',
    queryParameters: {'location': location, 'page': '$page'},
  ).toString();
  static String jobDetailPath(String id) => '/jobs/$id';
  static String jobApplyPath(String id) => '/jobs/$id/apply';
  static String marketplaceDetailPath(String id) => '/marketplace/$id';
  static String eventDetailPath(String id) => '/events/$id';
  static String localStorePath(String slug) => '/local-stores/$slug';
  static String carDetailPath(String id) => '/car-rentals/$id';
  static String adviserDetailPath(String id) => '/advisory/$id';
  static String advisoryOf(String type) => '/advisory?type=$type';
  static String loansGuidePath(String path) => '/loans/$path';
  static String blogPostPath(String slug) => '/blog/${Uri.encodeComponent(slug)}';
  static String blogCategoryPath(String slug) => '/blog/category/${Uri.encodeComponent(slug)}';
  static String storeClaimPath(String slug, String code) => '/local-stores/$slug/claim/${Uri.encodeComponent(code)}';

  /// Sign-in that returns to [from] afterwards.
  static String disputePath(String id) => '$disputes/${Uri.encodeComponent(id)}';
  static String messageThreadPath(String id) => '$messages/${Uri.encodeComponent(id)}';
  static String signInFrom(String from) => '$signIn?from=${Uri.encodeQueryComponent(from)}';

  static bool isAuthPath(String path) =>
      path == splash ||
      path == webFallback ||
      path == unavailable ||
      path == signIn ||
      path == signUp;

  /// Screens anyone can open without an account (like the website's public pages).
  /// Job applications are public too: the backend accepts guest applications.
  static bool isPublicPath(String path) =>
      isAuthPath(path) ||
      [accommodation, jobs, marketplace, explore, events, localStores, carRentals, advisory, loans, blog].any((p) => path == p || path.startsWith('$p/'));
}
