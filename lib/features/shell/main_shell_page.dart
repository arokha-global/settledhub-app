import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../shared/widgets/bottom_nav_bar.dart';
import '../platform_settings/presentation/public_settings_cubit.dart';

/// Tabs (Stays, Jobs, Market, Dashboard, Profile; switched-off modules hidden). Each tab keeps its own
/// navigation stack and scroll position (StatefulShellRoute.indexedStack),
/// as in app-divinecenter's CustomerShellPage.
class MainShellPage extends StatelessWidget {
  const MainShellPage({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: AppBottomNavBar(
        currentBranch: shell.currentIndex,
        settings: context.platformSettings,
        onTap: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
      ),
    );
  }
}
