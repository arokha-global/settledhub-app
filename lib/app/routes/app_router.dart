import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/accommodation/data/models/accommodation_model.dart';
import '../../features/accommodation/data/models/partner_home.dart';
import '../../features/accommodation/presentation/pages/accommodation_detail_page.dart';
import '../../features/accommodation/presentation/pages/accommodation_list_page.dart';
import '../../features/accommodation/presentation/pages/partner_home_page.dart';
import '../../features/advisory/data/models/adviser.dart';
import '../../features/advisory/presentation/pages/adviser_detail_page.dart';
import '../../features/advisory/presentation/pages/advisers_page.dart';
import '../../features/airport_pickup/presentation/pages/airport_pickup_page.dart';
import '../../features/airport_pickup/presentation/pages/pickup_request_page.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/splash_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/car_rentals/data/models/car_listing.dart';
import '../../features/car_rentals/presentation/pages/car_detail_page.dart';
import '../../features/car_rentals/presentation/pages/car_rentals_page.dart';
import '../../features/events/data/models/event_model.dart';
import '../../features/events/presentation/pages/event_detail_page.dart';
import '../../features/events/presentation/pages/events_list_page.dart';
import '../../features/blog/data/models/blog_post.dart';
import '../../features/blog/presentation/pages/blog_list_page.dart';
import '../../features/blog/presentation/pages/blog_post_page.dart';
import '../../features/explore/presentation/pages/explore_page.dart';
import '../../features/my_listings/presentation/pages/my_listings_page.dart';
import '../../features/disputes/presentation/disputes_pages.dart';
import '../../features/messages/presentation/pages/inbox_page.dart';
import '../../features/messages/presentation/pages/thread_page.dart';
import '../../features/notifications/presentation/notification_prefs_page.dart';
import '../../features/notifications/presentation/notifications_page.dart';
import '../../features/onboarding/data/onboarding_models.dart';
import '../../features/onboarding/presentation/pages/onboarding_page.dart';
import '../../features/partner/presentation/partner_hub_page.dart';
import '../../features/platform_settings/data/public_settings.dart';
import '../../features/platform_settings/presentation/availability_pages.dart';
import '../../features/platform_settings/presentation/public_settings_cubit.dart';
import '../../features/post_listing/presentation/pages/accommodation_form_page.dart';
import '../../features/post_listing/presentation/pages/marketplace_form_page.dart';
import '../../features/saved/presentation/pages/saved_page.dart';
import '../../features/financial_resources/presentation/pages/financial_guide_page.dart';
import '../../features/financial_resources/presentation/pages/financial_resources_page.dart';
import '../../features/jobs/data/models/job_model.dart';
import '../../features/local_stores/data/models/local_store.dart';
import '../../features/local_stores/presentation/pages/local_store_detail_page.dart';
import '../../features/local_stores/presentation/pages/local_stores_page.dart';
import '../../features/local_stores/presentation/pages/store_claim_page.dart';
import '../../features/jobs/presentation/pages/job_apply_page.dart';
import '../../features/jobs/presentation/pages/job_detail_page.dart';
import '../../features/jobs/presentation/pages/jobs_list_page.dart';
import '../../features/marketplace/data/models/marketplace_item.dart';
import '../../features/marketplace/presentation/pages/marketplace_detail_page.dart';
import '../../features/marketplace/presentation/pages/marketplace_list_page.dart';
import '../../features/profile/presentation/pages/edit_profile_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/shell/main_shell_page.dart';
import 'deep_links.dart';
import 'route_names.dart';
import 'web_fallback_page.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

GoRoute _page(String path, Widget Function(GoRouterState s) build) => GoRoute(
      path: path,
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => build(state),
    );

/// Re-runs the router's redirect whenever the auth state changes.
class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(List<Stream<Object?>> streams) {
    _subs = [for (final s in streams) s.listen((_) => notifyListeners())];
  }
  late final List<StreamSubscription<Object?>> _subs;

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }
}

/// Where a request for a switched-off module goes: the website sends its
/// hidden job portal home and shows a "not available" notice for the rest.
String? moduleRedirect(PublicSettings settings, Uri uri) {
  final module = PlatformModule.forPath(uri.path);
  if (module == null || settings.isEnabled(module)) return null;
  return kHiddenModules.contains(module) ? RouteNames.accommodation : RouteNames.unavailable;
}

/// Decides where a request for [path] should go given the auth [state].
/// Accommodation and auth screens are public; everything else needs an account.
String? authRedirect(AuthState state, Uri uri) {
  final path = uri.path;
  if (isWebOnlyPath(path)) return webFallbackLocation(uri);
  final signedIn = state is AuthAuthenticated;
  final settling = state is AuthInitial || (state is AuthLoading && path == RouteNames.splash);
  if (settling) return null;
  if (!signedIn && !RouteNames.isPublicPath(path)) {
    return RouteNames.signInFrom(uri.toString());
  }
  if (signedIn && (path == RouteNames.signIn || path == RouteNames.signUp)) {
    final from = uri.queryParameters['from'];
    return from != null && from.startsWith('/') ? from : RouteNames.dashboard;
  }
  return null;
}

/// Built once per app (in App's state) so it is not recreated on rebuilds.
GoRouter createRouter(AuthBloc auth, PublicSettingsCubit settings) => GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: RouteNames.splash,
      refreshListenable: _AuthRefresh([auth.stream, settings.stream]),
      redirect: (context, state) => moduleRedirect(settings.state, state.uri) ?? authRedirect(auth.state, state.uri),
      errorBuilder: (context, state) => WebFallbackPage(path: state.uri.path),
      routes: [
        // ----- Auth -----------------------------------------------------------
        GoRoute(path: RouteNames.splash, builder: (_, _) => const SplashPage()),
        GoRoute(path: RouteNames.unavailable, builder: (_, _) => const ModuleUnavailablePage()),
        GoRoute(
          path: RouteNames.webFallback,
          builder: (_, s) => WebFallbackPage(path: s.uri.queryParameters['path'] ?? '/'),
        ),
        GoRoute(
          path: RouteNames.signIn,
          builder: (_, s) => LoginPage(from: s.uri.queryParameters['from']),
        ),
        GoRoute(path: RouteNames.signUp, redirect: (_, s) => RouteNames.signIn),

        // ----- Tabs -----------------------------------------------------------
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => MainShellPage(shell: shell),
          branches: [
            StatefulShellBranch(routes: [
              GoRoute(
                path: RouteNames.accommodation,
                builder: (_, _) => const AccommodationListPage(),
                routes: [
                  GoRoute(
                    path: 'partner/:id',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (_, s) => PartnerHomePage(
                      id: int.tryParse(s.pathParameters['id']!) ?? 0,
                      location: s.uri.queryParameters['location'] ?? 'london',
                      page: int.tryParse(s.uri.queryParameters['page'] ?? '') ?? 1,
                      preview: s.extra is PartnerHome ? s.extra as PartnerHome : null,
                    ),
                  ),
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (_, s) => AccommodationDetailPage(
                      id: s.pathParameters['id']!,
                      preview: s.extra is Accommodation ? s.extra as Accommodation : null,
                    ),
                  ),
                ],
              ),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                path: RouteNames.jobs,
                builder: (_, _) => const JobsListPage(),
                routes: [
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (_, s) => JobDetailPage(
                      id: s.pathParameters['id']!,
                      preview: s.extra is Job ? s.extra as Job : null,
                    ),
                    routes: [
                      GoRoute(
                        path: 'apply',
                        parentNavigatorKey: rootNavigatorKey,
                        builder: (_, s) => JobApplyPage(
                          id: s.pathParameters['id']!,
                          job: s.extra is Job ? s.extra as Job : null,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                path: RouteNames.marketplace,
                builder: (_, _) => const MarketplaceListPage(),
                routes: [
                  GoRoute(
                    path: ':id',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (_, s) => MarketplaceDetailPage(
                      id: s.pathParameters['id']!,
                      preview: s.extra is MarketplaceItem ? s.extra as MarketplaceItem : null,
                    ),
                  ),
                ],
              ),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: RouteNames.dashboard, builder: (_, _) => const DashboardPage()),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(path: RouteNames.profile, builder: (_, _) => const ProfilePage()),
            ]),
          ],
        ),

        // ----- Pushed over the tabs -------------------------------------------
        _page(
          RouteNames.onboarding,
          (s) => OnboardingPage(startAt: OnboardingStep.fromQuery(s.uri.queryParameters['step'])),
        ),
        _page(RouteNames.messages, (s) {
          final thread = s.uri.queryParameters['thread'];
          return thread == null || thread.isEmpty ? const InboxPage() : ThreadPage(threadId: thread);
        }),
        _page('${RouteNames.messages}/:id', (s) => ThreadPage(threadId: s.pathParameters['id']!)),
        _page(RouteNames.notifications, (_) => const NotificationsPage()),
        _page(RouteNames.notificationPrefs, (_) => const NotificationPrefsPage()),
        _page(RouteNames.disputes, (_) => const DisputesPage()),
        _page(RouteNames.partnerHub, (_) => const PartnerHubPage()),
        _page('${RouteNames.disputes}/:id', (s) => DisputeDetailPage(id: s.pathParameters['id']!)),
        _page(RouteNames.editProfile, (_) => const EditProfilePage()),
        _page(RouteNames.saved, (_) => const SavedPage()),
        _page(RouteNames.myListings, (_) => const MyListingsPage()),
        _page(RouteNames.postAccommodation, (_) => const AccommodationFormPage()),
        _page(RouteNames.postMarketplace, (_) => const MarketplaceFormPage()),
        _page(RouteNames.editAccommodation, (s) => AccommodationFormPage(editId: s.pathParameters['id']!)),
        _page(RouteNames.editMarketplace, (s) => MarketplaceFormPage(editId: s.pathParameters['id']!)),

        // ----- Explore hub ----------------------------------------------------
        _page(RouteNames.explore, (_) => const ExplorePage()),
        _page(RouteNames.events, (_) => const EventsListPage()),
        _page(
          RouteNames.eventDetail,
          (s) => EventDetailPage(
            id: s.pathParameters['id']!,
            preview: s.extra is EventItem ? s.extra as EventItem : null,
          ),
        ),
        _page(RouteNames.localStores, (_) => const LocalStoresPage()),
        _page(RouteNames.carRentals, (_) => const CarRentalsPage()),
        _page(RouteNames.airportPickup, (_) => const AirportPickupPage()),
        _page(RouteNames.airportPickupRequest, (_) => const PickupRequestPage()),
        _page(
          RouteNames.advisory,
          (s) => AdvisersPage(
            kind: AdviserKind.fromQuery(s.uri.queryParameters['type'], s.uri.queryParameters['finTab']),
          ),
        ),
        _page(
          RouteNames.adviserDetail,
          (s) => AdviserDetailPage(
            id: s.pathParameters['id']!,
            preview: s.extra is Adviser ? s.extra! as Adviser : null,
          ),
        ),
        _page(RouteNames.loans, (_) => const FinancialResourcesPage()),
        _page(RouteNames.blog, (_) => const BlogListPage()),
        _page(RouteNames.blogCategory, (s) => BlogListPage(categorySlug: s.pathParameters['slug'])),
        _page(
          RouteNames.blogPost,
          (s) => BlogPostPage(
            slug: s.pathParameters['slug']!,
            preview: s.extra is BlogPost ? s.extra! as BlogPost : null,
          ),
        ),
        _page(RouteNames.loansGuide, (s) => FinancialGuidePage(path: s.pathParameters['guide']!)),
        _page(
          RouteNames.carDetail,
          (s) => CarDetailPage(
            id: s.pathParameters['id']!,
            preview: s.extra is CarListing ? s.extra as CarListing : null,
          ),
        ),
        _page(
          RouteNames.localStoreDetail,
          (s) => LocalStoreDetailPage(
            slug: s.pathParameters['slug']!,
            preview: s.extra is LocalStore ? s.extra as LocalStore : null,
          ),
        ),
        _page(
          RouteNames.storeClaim,
          (s) => StoreClaimPage(
            slug: s.pathParameters['slug']!,
            code: s.pathParameters['code']!,
            preview: s.extra is (LocalStore?, StorePromotion) ? s.extra as (LocalStore?, StorePromotion) : null,
          ),
        ),
      ],
    );
