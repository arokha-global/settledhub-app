import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:settledhub_app/app/routes/app_router.dart';
import 'package:settledhub_app/app/routes/route_names.dart';
import 'package:settledhub_app/core/theme/app_theme.dart';
import 'package:settledhub_app/core/theme/theme_cubit.dart';
import 'package:settledhub_app/features/explore/presentation/pages/explore_page.dart';
import 'package:settledhub_app/features/platform_settings/data/public_settings.dart';
import 'package:settledhub_app/features/platform_settings/data/settings_repository.dart';
import 'package:settledhub_app/features/platform_settings/presentation/availability_pages.dart';
import 'package:settledhub_app/features/platform_settings/presentation/public_settings_cubit.dart';
import 'package:settledhub_app/shared/widgets/bottom_nav_bar.dart';

class _MockRepo extends Mock implements SettingsRepository {}

PublicSettings _off(List<String> keys) => PublicSettings.fromJson({
  'modules': {for (final k in keys) k: false},
});

Widget _wrap(Widget child, PublicSettings settings) => MultiBlocProvider(
  providers: [
    BlocProvider(create: (_) => PublicSettingsCubit(repository: _MockRepo(), initial: settings)),
    BlocProvider(create: (_) => ThemeCubit()),
  ],
  child: MaterialApp(theme: AppTheme.light, home: child),
);

void main() {
  group('PublicSettings.fromJson', () {
    test('reads the backend response', () {
      final s = PublicSettings.fromJson({
        'modules': {'accommodation': true, 'events': false, 'car_rentals': false},
        'maintenance': {'enabled': true, 'message': '  Back at 6pm  '},
        'contact': {'supportEmail': 'help@settledhub.com'},
        'listingRules': {'maxImages': 12},
      });
      expect(s.disabled, {PlatformModule.events, PlatformModule.carRentals});
      expect(s.maintenanceEnabled, isTrue);
      expect(s.maintenanceMessage, 'Back at 6pm');
      expect(s.supportEmail, 'help@settledhub.com');
      expect(s.maxImages, 12);
    });

    test('missing or odd values fall back to everything on', () {
      final s = PublicSettings.fromJson({'modules': 'nope', 'maintenance': null});
      expect(s.disabled, isEmpty);
      expect(s.maintenanceEnabled, isFalse);
      expect(s, PublicSettings.defaults);
    });

    test('jobs stay hidden like on the website, whatever the switch says', () {
      expect(PublicSettings.defaults.isEnabled(PlatformModule.jobs), isFalse);
      expect(
        PublicSettings.fromJson({
          'modules': {'jobs': true},
        }).isEnabled(PlatformModule.jobs),
        isFalse,
      );
      expect(PublicSettings.defaults.isEnabled(PlatformModule.marketplace), isTrue);
    });

    test('maps paths to modules like the website', () {
      expect(PlatformModule.forPath('/events/abc'), PlatformModule.events);
      expect(PlatformModule.forPath('/airport-pickup/request'), PlatformModule.airportPickup);
      expect(PlatformModule.forPath('/eventsx'), isNull);
      expect(PlatformModule.forPath('/dashboard'), isNull);
    });
  });

  group('moduleRedirect', () {
    final events = Uri.parse('/events/e1');
    test('leaves enabled modules and other pages alone', () {
      expect(moduleRedirect(PublicSettings.defaults, events), isNull);
      expect(moduleRedirect(_off(['events']), Uri.parse('/dashboard')), isNull);
    });

    test('switched-off modules show the notice', () {
      expect(moduleRedirect(_off(['events']), events), RouteNames.unavailable);
    });

    test('hidden jobs go home', () {
      expect(moduleRedirect(PublicSettings.defaults, Uri.parse('/jobs/j1/apply')), RouteNames.accommodation);
    });

    test('the notice page itself is public', () {
      expect(RouteNames.isPublicPath(RouteNames.unavailable), isTrue);
    });
  });

  group('PublicSettingsCubit', () {
    late _MockRepo repo;
    setUp(() => repo = _MockRepo());

    test('loads settings and keeps them when a refresh fails', () async {
      when(() => repo.fetchPublic()).thenAnswer((_) async => _off(['blog']));
      final cubit = PublicSettingsCubit(repository: repo);
      await cubit.load();
      expect(cubit.state.isEnabled(PlatformModule.blog), isFalse);

      when(() => repo.fetchPublic()).thenThrow(Exception('offline'));
      await cubit.load();
      expect(cubit.state.isEnabled(PlatformModule.blog), isFalse);
    });

    test('ignores a slow response that a newer one overtook', () async {
      final slow = Completer<PublicSettings>();
      when(() => repo.fetchPublic()).thenAnswer((_) => slow.future);
      final cubit = PublicSettingsCubit(repository: repo);
      final first = cubit.load();

      when(() => repo.fetchPublic()).thenAnswer((_) async => _off(['events']));
      await cubit.load();
      slow.complete(PublicSettings.defaults);
      await first;
      expect(cubit.state.isEnabled(PlatformModule.events), isFalse);
    });
  });

  group('screens', () {
    testWidgets('bottom bar drops hidden and switched-off tabs', (tester) async {
      int? tapped;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: AppBottomNavBar(
              currentBranch: 2,
              settings: _off(['accommodation']),
              onTap: (b) => tapped = b,
            ),
          ),
        ),
      );
      expect(find.text('Stays'), findsNothing);
      expect(find.text('Jobs'), findsNothing);
      expect(find.text('Market'), findsOneWidget);
      expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 0);

      await tester.tap(find.text('Profile'));
      expect(tapped, 4);
    });

    testWidgets('Explore lists only enabled services', (tester) async {
      await tester.pumpWidget(_wrap(const ExplorePage(), _off(['events', 'blog'])));
      expect(find.text('Events'), findsNothing);
      expect(find.text('Local Stores'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Appearance'), 200);
      expect(find.text('Blog'), findsNothing);
    });

    testWidgets('maintenance notice uses the admin message or the website default', (tester) async {
      var retried = false;
      await tester.pumpWidget(
        MaterialApp(
          home: MaintenancePage(message: '', onRetry: () => retried = true),
        ),
      );
      expect(find.text('We’ll be back shortly'), findsOneWidget);
      expect(find.textContaining('down for planned maintenance'), findsOneWidget);
      expect(find.text('Staff sign in'), findsNothing);
      await tester.tap(find.text('Try again'));
      expect(retried, isTrue);
    });

    testWidgets('unavailable notice matches the website copy', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: ModuleUnavailablePage()));
      expect(find.text('This service isn’t available right now'), findsOneWidget);
      expect(find.text('Back to the home page'), findsOneWidget);
    });
  });
}
