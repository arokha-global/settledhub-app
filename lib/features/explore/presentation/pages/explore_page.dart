import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/theme_mode_selector.dart';
import '../../../platform_settings/data/public_settings.dart';
import '../../../platform_settings/presentation/public_settings_cubit.dart';

class ExploreModule {
  const ExploreModule(this.title, this.subtitle, this.icon, this.path);
  final String title;
  final String subtitle;
  final IconData icon;
  final String path;

  PlatformModule? get module => PlatformModule.forPath(path);
}

/// The website's other services, kept off the bottom bar (which stays at five tabs).
const List<ExploreModule> kExploreModules = [
  ExploreModule('Events', 'Discover events happening in your city', Icons.event_outlined, RouteNames.events),
  ExploreModule(
    'Local Stores',
    'Local shops with exclusive student discount codes',
    Icons.storefront_outlined,
    RouteNames.localStores,
  ),
  ExploreModule(
    'Car Rentals',
    'Rent or buy affordable cars across the UK',
    Icons.directions_car_outlined,
    RouteNames.carRentals,
  ),
  ExploreModule(
    'Airport Pickup',
    'Request a driver for your arrival in the UK',
    Icons.flight_land,
    RouteNames.airportPickup,
  ),
  ExploreModule(
    'Advisory',
    'Legal, financial, immigration and career advisers',
    Icons.support_agent_outlined,
    RouteNames.advisory,
  ),
  ExploreModule(
    'Financial Resources',
    'Bank accounts, credit score, tax and emergency support',
    Icons.account_balance_outlined,
    RouteNames.loans,
  ),
  ExploreModule('Blog', 'Tips and guides for settling in the UK', Icons.article_outlined, RouteNames.blog),
];

/// Explore hub (opened from the Stays tab and the dashboard). Public.
class ExplorePage extends StatelessWidget {
  const ExplorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.platformSettings;
    final modules = kExploreModules.where((m) => settings.isPathEnabled(m.path)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Explore')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: modules.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          if (i == modules.length) return const Card(child: ThemeModeSelector());
          final m = modules[i];
          return Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: context.colors.primaryLight, borderRadius: BorderRadius.circular(12)),
                child: Icon(m.icon, color: context.colors.primary),
              ),
              title: Text(m.title, style: theme.textTheme.titleMedium),
              subtitle: Text(m.subtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(m.path),
            ),
          );
        },
      ),
    );
  }
}

/// App bar button that opens the Explore hub.
class ExploreButton extends StatelessWidget {
  const ExploreButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Explore',
    icon: const Icon(Icons.explore_outlined),
    onPressed: () => context.push(RouteNames.explore),
  );
}
