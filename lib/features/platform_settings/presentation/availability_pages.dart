import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/route_names.dart';
import '../../../core/constants/app_colors.dart';

/// A module an admin switched off (website: SiteAvailabilityGate's ModuleUnavailable).
class ModuleUnavailablePage extends StatelessWidget {
  const ModuleUnavailablePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: _Notice(
      icon: Icons.block_outlined,
      iconColor: context.colors.textTertiary,
      iconBackground: context.colors.surfaceMuted,
      title: 'This service isn’t available right now',
      message: 'We’ve paused this part of SettledHub for the moment. Everything else is working as usual.',
      action: FilledButton(
        onPressed: () => context.go(RouteNames.accommodation),
        child: const Text('Back to the home page'),
      ),
    ),
  );
}

/// Maintenance mode for everyone except admins (website: MaintenanceNotice).
class MaintenancePage extends StatelessWidget {
  const MaintenancePage({super.key, required this.message, required this.onRetry, this.onStaffSignIn});

  final String message;
  final VoidCallback onRetry;
  final VoidCallback? onStaffSignIn;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: _Notice(
        icon: Icons.build_outlined,
        iconColor: context.colors.warning,
        iconBackground: context.colors.warningLight,
        title: 'We’ll be back shortly',
        message: message.isEmpty ? 'SettledHub is down for planned maintenance. Please check back soon.' : message,
        action: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
            if (onStaffSignIn != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onStaffSignIn, child: const Text('Staff sign in')),
            ],
          ],
        ),
      ),
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.title,
    required this.message,
    required this.action,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final String message;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: iconBackground, shape: BoxShape.circle),
              child: Icon(icon, size: 40, color: iconColor),
            ),
            const SizedBox(height: 24),
            Text(title, style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            Text(message, style: theme.textTheme.bodyLarge, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            action,
          ],
        ),
      ),
    );
  }
}
