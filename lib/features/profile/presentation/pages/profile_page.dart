import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../../../shared/widgets/detail_widgets.dart';
import '../../../../shared/widgets/theme_mode_selector.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../widgets/delete_account_dialog.dart';

/// Account overview (website: /dashboard/profile + /dashboard/settings).
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Future<void> _confirmSignOut(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('You can sign back in at any time.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(100, 44)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) context.read<AuthBloc>().add(const AuthLogoutRequested());
  }

  static void _web(String url) => launchExternal(Uri.parse(url));

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AuthBloc>().state;
    if (state is! AuthAuthenticated) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final user = state.user;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: RefreshIndicator(
        onRefresh: () async => context.read<AuthBloc>().add(const AuthUserRefreshRequested()),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            _Header(user: user),
            const SizedBox(height: 20),
            _Details(user: user),
            const SizedBox(height: 20),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.edit_outlined),
                    title: const Text('Edit profile'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(RouteNames.editProfile),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.school_outlined),
                    title: const Text('Study, arrival and interests'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(RouteNames.onboarding),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.handshake_outlined),
                    title: const Text('Partner hub'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(RouteNames.partnerHub),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.report_outlined),
                    title: const Text('Disputes'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(RouteNames.disputes),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.list_alt),
                    title: const Text('My listings'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(RouteNames.myListings),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.bookmark_border),
                    title: const Text('Saved'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(RouteNames.saved),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.notifications_none),
                    title: const Text('Notifications'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(RouteNames.notifications),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Card(child: ThemeModeSelector()),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.help_outline),
                    title: const Text('Help & contact'),
                    trailing: const Icon(Icons.open_in_new, size: 18),
                    onTap: () => _web(AppConfig.contactUrl),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.description_outlined),
                    title: const Text('Terms of Service'),
                    trailing: const Icon(Icons.open_in_new, size: 18),
                    onTap: () => _web(AppConfig.termsUrl),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: const Text('Privacy Policy'),
                    trailing: const Icon(Icons.open_in_new, size: 18),
                    onTap: () => _web(AppConfig.privacyUrl),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: context.colors.error),
              onPressed: () => _confirmSignOut(context),
              icon: const Icon(Icons.logout),
              label: const Text('Sign out'),
            ),
            const SizedBox(height: 8),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: context.colors.error),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                if (await showDeleteAccountDialog(context)) {
                  messenger.showSnackBar(const SnackBar(content: Text('Your account has been deleted.')));
                }
              },
              child: const Text('Delete account'),
            ),
            const SizedBox(height: 16),
            FutureBuilder<PackageInfo>(
              future: PackageInfo.fromPlatform(),
              builder: (_, snap) => Center(
                child: Text(
                  snap.hasData ? 'Version ${snap.data!.version} (${snap.data!.buildNumber})' : '',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.user});
  final UserEntity user;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        CircleAvatar(
          radius: 34,
          backgroundColor: context.colors.primaryLight,
          foregroundImage: user.avatar == null ? null : NetworkImage(user.avatar!),
          child: Text(
            Formatters.initials(user.name),
            style: TextStyle(fontSize: 22, color: context.colors.primary, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(user.name.isEmpty ? 'Your account' : user.name, style: theme.textTheme.titleLarge),
              const SizedBox(height: 2),
              Text(user.email, style: theme.textTheme.bodyMedium),
              if (user.roles.any((r) => r != 'USER')) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: user.roles
                      .where((r) => r != 'USER')
                      .map((r) => Chip(label: Text(Formatters.label(r)), visualDensity: VisualDensity.compact))
                      .toList(),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.user});
  final UserEntity user;

  @override
  Widget build(BuildContext context) {
    final rows = <(IconData, String, String?)>[
      (Icons.school_outlined, 'University', user.university),
      (Icons.location_city_outlined, 'City', user.city),
      (Icons.phone_outlined, 'Phone', user.phone),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            for (final (icon, label, value) in rows)
              ListTile(
                dense: true,
                leading: Icon(icon, color: context.colors.textTertiary),
                title: Text(label, style: Theme.of(context).textTheme.bodySmall),
                subtitle: Text(
                  value ?? 'Not added',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(color: value == null ? context.colors.textTertiary : null),
                ),
              ),
            if (user.bio != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(user.bio!, style: Theme.of(context).textTheme.bodyMedium),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
