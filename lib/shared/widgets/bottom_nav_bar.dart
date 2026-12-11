import 'package:flutter/material.dart';

import '../../features/platform_settings/data/public_settings.dart';

/// One bottom tab; [module] ties it to an admin module switch.
class AppTab {
  const AppTab(this.destination, [this.module]);
  final NavigationDestination destination;
  final PlatformModule? module;
}

/// Main tabs: Stays, Jobs, Market, Dashboard, Profile, in shell branch order.
class AppBottomNavBar extends StatelessWidget {
  const AppBottomNavBar({super.key, required this.currentBranch, required this.onTap, required this.settings});

  final int currentBranch;
  final ValueChanged<int> onTap;
  final PublicSettings settings;

  static const tabs = [
    AppTab(
      NavigationDestination(icon: Icon(Icons.home_work_outlined), selectedIcon: Icon(Icons.home_work), label: 'Stays'),
      PlatformModule.accommodation,
    ),
    AppTab(
      NavigationDestination(icon: Icon(Icons.work_outline), selectedIcon: Icon(Icons.work), label: 'Jobs'),
      PlatformModule.jobs,
    ),
    AppTab(
      NavigationDestination(
        icon: Icon(Icons.storefront_outlined),
        selectedIcon: Icon(Icons.storefront),
        label: 'Market',
      ),
      PlatformModule.marketplace,
    ),
    AppTab(
      NavigationDestination(
        icon: Icon(Icons.dashboard_outlined),
        selectedIcon: Icon(Icons.dashboard),
        label: 'Dashboard',
      ),
    ),
    AppTab(NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile')),
  ];

  /// Branch indexes of the tabs to show.
  static List<int> visibleBranches(PublicSettings settings) => [
    for (var i = 0; i < tabs.length; i++)
      if (tabs[i].module == null || settings.isEnabled(tabs[i].module!)) i,
  ];

  @override
  Widget build(BuildContext context) {
    final visible = visibleBranches(settings);
    final selected = visible.indexOf(currentBranch);
    return NavigationBar(
      selectedIndex: selected < 0 ? 0 : selected,
      onDestinationSelected: (i) => onTap(visible[i]),
      destinations: [for (final b in visible) tabs[b].destination],
    );
  }
}
