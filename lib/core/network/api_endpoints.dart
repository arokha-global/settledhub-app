/// Backend paths (relative to EnvConfig.apiBaseUrl, which ends in /api).
/// Mirrors API.* in frontend-settledhub/src/lib/api.ts.
class ApiEndpoints {
  ApiEndpoints._();

  // ----- Auth (backend-settledhub/src/auth/auth.controller.ts) ---------------
  static const String loginCodeRequest = '/auth/login-code/request';
  static const String loginCodeVerify = '/auth/login-code/verify';
  static const String signupComplete = '/auth/signup/complete';
  static const String googleMobile = '/auth/google/mobile';
  static const String signout = '/auth/signout';
  static const String session = '/auth/session';
  static const String csrf = '/auth/csrf';

  static const String publicSettings = '/v1/settings/public';

  // ----- Current user -------------------------------------------------------
  static const String me = '/v1/users/me';
  static const String onboarding = '/v1/users/me/onboarding';

  // ----- Messages (qa) --------------------------------------------------------
  static const String messageThreads = '/v1/messages/threads';
  static const String messagesUnread = '/v1/messages/unread-count';
  static String messageThread(String id) => '/v1/messages/threads/$id';
  static String threadMessages(String id) => '/v1/messages/threads/$id/messages';
  static String threadRead(String id) => '/v1/messages/threads/$id/read';
  static String threadBlock(String id) => '/v1/messages/threads/$id/block';
  static String messageReport(String threadId, String messageId) =>
      '/v1/messages/threads/$threadId/messages/$messageId/report';
  static const String myListings = '/v1/users/me/listings';
  static const String mySaved = '/v1/users/me/saved';

  // ----- Accommodation -----------------------------------------------------
  static const String accommodation = '/v1/accommodation';
  static String accommodationById(String id) => '/v1/accommodation/$id';
  static String accommodationEnquiry(String id) => '/v1/accommodation/$id/enquiry';
  static const String partnerHomes = '/v1/amber/inventories';
  static String partnerHome(int id) => '/v1/amber/inventories/$id';
  static const String partnerLeads = '/v1/amber/leads';

  // ----- Jobs (cursor pagination) ------------------------------------------
  static const String jobs = '/v1/jobs';
  static String jobById(String id) => '/v1/jobs/$id';
  static String jobApply(String id) => '/v1/jobs/$id/apply';

  // ----- Marketplace (page pagination; prices in pence) ---------------------
  static const String marketplace = '/v1/marketplace';
  static String marketplaceById(String id) => '/v1/marketplace/$id';

  // ----- Events (page pagination; ticket price in pence) -------------------
  static const String events = '/v1/events';
  static String eventById(String id) => '/v1/events/$id';

  // ----- Local stores (opened by slug; page pagination) --------------------
  static const String localStores = '/v1/local-stores';
  static String localStoreBySlug(String slug) => '/v1/local-stores/${Uri.encodeComponent(slug)}';

  // ----- Car rentals (page pagination; prices and deposit in pence) --------
  static const String carRentals = '/v1/car-rentals';
  static String carRentalById(String id) => '/v1/car-rentals/$id';

  // ----- Uploads (images up to 5 MB, multipart field "file")
  static const String uploadDocument = '/v1/upload/document';

  // ----- Blog
  static const String blogs = '/v1/blogs/public';
  static const String blogCategories = '/v1/blogs/public/categories';
  static String blogBySlug(String slug) => '/v1/blogs/public/${Uri.encodeComponent(slug)}';

  // ----- Advisory and financial resources (/loans on the website)
  static const String advisers = '/v1/advisers';
  static String adviserById(String id) => '/v1/advisers/${Uri.encodeComponent(id)}';
  static const String financialCategories = '/v1/financial-resources/categories';
  static const String advisorRequests = '/v1/financial-resources/advisor-requests';

  // ----- Airport pickup (guests accepted by the API; the website requires sign-in)
  static const String airportPickupRequests = '/v1/airport-pickup/requests';

  // ----- Notifications -----------------------------------------------------
  static const String notifications = '/v1/notifications';
  static const String disputes = '/v1/disputes';
  static String dispute(String id) => '/v1/disputes/$id';
  static String disputeComments(String id) => '/v1/disputes/$id/comments';
  static const String listingViews = '/v1/listing-views';
  static const String partnerDashboard = '/v1/partner/dashboard';
  static const String dashboardOverview = '/v1/dashboard/overview';
  static const String dashboardListings = '/v1/dashboard/listings';
  static String resubmitListing(String module, String id) => '/v1/dashboard/listings/$module/$id/resubmit';
  static const String notificationsReadAll = '/v1/notifications/read-all';
  static const String notificationsUnread = '/v1/notifications/unread-count';
  static const String notificationPrefs = '/v1/notifications/preferences';
  static String notificationRead(String id) => '/v1/notifications/$id/read';

  /// Writes the backend's CsrfMiddleware does not check (auth.controller exempt list).
  static const List<String> csrfExempt = [
    '/auth/signup',
    '/auth/callback/credentials',
    '/auth/login-code',
    '/auth/signout',
    '/auth/google',
    '/auth/forgot-password',
    '/auth/reset-password',
    '/auth/verify-email',
    '/auth/csrf',
    '/health',
  ];

  static bool isCsrfExempt(String path) => csrfExempt.any((p) => path == p || path.startsWith('$p/'));

  /// Auth calls never carry the bearer token and never trigger a logout on 401.
  static bool isAuthPath(String path) => path.startsWith('/auth/') && path != session;
}
